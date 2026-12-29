package test

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"os"
	"os/exec"
	"path/filepath"
	"slices"
	"strings"
	"time"

	corev1 "k8s.io/api/core/v1"
	apiextensionsv1 "k8s.io/apiextensions-apiserver/pkg/apis/apiextensions/v1"
	apierrors "k8s.io/apimachinery/pkg/api/errors"
	"k8s.io/apimachinery/pkg/api/meta"
	metav1 "k8s.io/apimachinery/pkg/apis/meta/v1"
	"k8s.io/apimachinery/pkg/apis/meta/v1/unstructured"
	"k8s.io/apimachinery/pkg/types"
	"k8s.io/apimachinery/pkg/util/wait"
	utilyaml "k8s.io/apimachinery/pkg/util/yaml"
	"k8s.io/client-go/discovery"
	"k8s.io/client-go/discovery/cached/memory"
	"k8s.io/client-go/dynamic"
	"k8s.io/client-go/rest"
	"k8s.io/client-go/restmapper"
	"sigs.k8s.io/controller-runtime/pkg/envtest"
	"sigs.k8s.io/yaml"
)

const runtimeCRDsPath = "runtime-crds.yaml"

var crdResource = apiextensionsv1.SchemeGroupVersion.WithResource("customresourcedefinitions")

const (
	repoRoot     = ".."
	fieldManager = "kustomize-controller"
	// Flux retries a failed apply; one more pass models that for objects
	// that only needed something applied after them.
	applyPasses = 2
)

// renderedApplier is what applies manifests, a Flux object or an Experiment, as
// tools/render-env.sh leaves it.
type renderedApplier struct {
	Name            string `json:"name"`
	Namespace       string `json:"namespace"`
	CreateNamespace bool   `json:"createNamespace"`
	Objects         []*unstructured.Unstructured
}

type appliedObject struct {
	Applier renderedApplier
	Object  *unstructured.Unstructured
}

// rehearse renders an Env, applies it to a throwaway API server the
// way Flux would sync it from scratch, and stops the server again.
func rehearse(ctx context.Context, env, renderDir string, log io.Writer) (RehearsalResult, error) {
	if err := renderEnv(env, renderDir, log); err != nil {
		return RehearsalResult{}, err
	}
	appliers, err := readRender(renderDir)
	if err != nil {
		return RehearsalResult{}, err
	}
	return withAPIServer(func(cfg *rest.Config) (RehearsalResult, error) {
		return applyRender(ctx, cfg, appliers)
	})
}

func renderEnv(env, renderDir string, log io.Writer) error {
	cmd := exec.Command("tools/render-env.sh", env, renderDir)
	cmd.Dir = repoRoot
	cmd.Stdout, cmd.Stderr = log, log
	if err := cmd.Run(); err != nil {
		return fmt.Errorf("tools/render-env.sh: %w", err)
	}
	return nil
}

func readRender(renderDir string) ([]renderedApplier, error) {
	entries, err := os.ReadDir(renderDir)
	if err != nil {
		return nil, err
	}
	var appliers []renderedApplier
	for _, entry := range entries {
		applier, err := readApplier(filepath.Join(renderDir, entry.Name()))
		if err != nil {
			return nil, fmt.Errorf("render of %s: %w", entry.Name(), err)
		}
		appliers = append(appliers, applier)
	}
	return appliers, nil
}

func readApplier(dir string) (renderedApplier, error) {
	var applier renderedApplier
	description, err := os.ReadFile(filepath.Join(dir, "applier.json"))
	if err != nil {
		return applier, err
	}
	if err := json.Unmarshal(description, &applier); err != nil {
		return applier, err
	}
	applier.Objects, err = readObjects(filepath.Join(dir, "manifests.yaml"))
	return applier, err
}

func readObjects(path string) ([]*unstructured.Unstructured, error) {
	file, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer file.Close()
	decoder := utilyaml.NewYAMLOrJSONDecoder(file, 4096)
	var objects []*unstructured.Unstructured
	for {
		var content map[string]any
		err := decoder.Decode(&content)
		if errors.Is(err, io.EOF) {
			return objects, nil
		}
		if err != nil {
			return nil, err
		}
		if len(content) > 0 {
			objects = append(objects, &unstructured.Unstructured{Object: content})
		}
	}
}

// withAPIServer runs use against a fresh envtest kube-apiserver and etcd, on
// ports and in a temp directory envtest picks, and always stops them.
func withAPIServer(use func(*rest.Config) (RehearsalResult, error)) (result RehearsalResult, err error) {
	assets, err := envtestAssets()
	if err != nil {
		return result, err
	}
	server := &envtest.Environment{BinaryAssetsDirectory: assets}
	cfg, err := server.Start()
	if err != nil {
		return result, fmt.Errorf("starting the throwaway API server: %w", err)
	}
	defer func() { err = errors.Join(err, server.Stop()) }()
	return use(cfg)
}

// envtestAssets is KUBEBUILDER_ASSETS when set, else the envtest binaries
// mise pins in .tool-versions.
func envtestAssets() (string, error) {
	if assets := os.Getenv("KUBEBUILDER_ASSETS"); assets != "" {
		return assets, nil
	}
	cmd := exec.Command("mise", "where", "github:kubernetes-sigs/controller-tools")
	cmd.Dir = repoRoot
	out, err := cmd.Output()
	if err != nil {
		return "", fmt.Errorf("finding the envtest binaries (mise install): %w", err)
	}
	return filepath.Join(strings.TrimSpace(string(out)), "envtest"), nil
}

type cluster struct {
	client dynamic.Interface
	mapper *restmapper.DeferredDiscoveryRESTMapper
}

func applyRender(ctx context.Context, cfg *rest.Config, appliers []renderedApplier) (RehearsalResult, error) {
	c, err := connect(cfg)
	if err != nil {
		return RehearsalResult{}, err
	}
	crds, namespaces, rest := phases(objectsOf(appliers))
	refusals := c.applyAll(ctx, crds)
	refusals = append(refusals, c.awaitEstablished(ctx, crds)...)
	c.mapper.Reset()
	refusals = append(refusals, c.createNamespaces(ctx, appliers)...)
	refusals = append(refusals, c.applyAll(ctx, namespaces)...)
	uncovered, mapped := c.splitUncovered(rest)
	refusals = append(refusals, c.applyWithRetry(ctx, mapped)...)
	return RehearsalResult{Refusals: refusals, Uncovered: uncovered}, nil
}

func connect(cfg *rest.Config) (cluster, error) {
	client, err := dynamic.NewForConfig(cfg)
	if err != nil {
		return cluster{}, err
	}
	discover, err := discovery.NewDiscoveryClientForConfig(cfg)
	if err != nil {
		return cluster{}, err
	}
	return cluster{client: client, mapper: restmapper.NewDeferredDiscoveryRESTMapper(memory.NewMemCacheClient(discover))}, nil
}

func objectsOf(appliers []renderedApplier) []appliedObject {
	var objects []appliedObject
	for _, applier := range appliers {
		for _, object := range applier.Objects {
			objects = append(objects, appliedObject{Applier: applier, Object: object})
		}
	}
	return objects
}

// phases splits objects the way a sync from scratch needs them: CRDs, then
// Namespaces, then the rest with webhooks and APIServices last, since with
// no controllers running they would refuse or hide everything after them.
func phases(objects []appliedObject) (crds, namespaces, rest []appliedObject) {
	var last []appliedObject
	for _, object := range objects {
		switch object.Object.GroupVersionKind().GroupKind().String() {
		case "CustomResourceDefinition.apiextensions.k8s.io":
			crds = append(crds, object)
		case "Namespace":
			namespaces = append(namespaces, object)
		case "ValidatingWebhookConfiguration.admissionregistration.k8s.io",
			"MutatingWebhookConfiguration.admissionregistration.k8s.io",
			"APIService.apiregistration.k8s.io":
			last = append(last, object)
		default:
			rest = append(rest, object)
		}
	}
	return crds, namespaces, append(rest, last...)
}

func (c cluster) splitUncovered(objects []appliedObject) (uncovered []ObjectRef, mapped []appliedObject) {
	for _, object := range objects {
		if _, err := c.mapping(object.Object); meta.IsNoMatchError(err) {
			uncovered = append(uncovered, refOf(object))
		} else {
			mapped = append(mapped, object)
		}
	}
	return uncovered, mapped
}

func (c cluster) applyWithRetry(ctx context.Context, objects []appliedObject) []Refusal {
	pending := objects
	var refusals []Refusal
	for range applyPasses {
		refusals = c.applyAll(ctx, pending)
		pending = refusedObjects(objects, refusals)
	}
	return refusals
}

func refusedObjects(objects []appliedObject, refusals []Refusal) []appliedObject {
	var refused []appliedObject
	for _, object := range objects {
		if slices.ContainsFunc(refusals, func(r Refusal) bool { return r.Object == refOf(object) }) {
			refused = append(refused, object)
		}
	}
	return refused
}

func (c cluster) applyAll(ctx context.Context, objects []appliedObject) []Refusal {
	var refusals []Refusal
	for _, object := range objects {
		if err := c.apply(ctx, object); err != nil {
			refusals = append(refusals, Refusal{Object: refOf(object), Message: err.Error()})
		}
	}
	return refusals
}

// apply sends one object the way Flux's server-side apply does, with
// unknown and duplicate fields refused.
func (c cluster) apply(ctx context.Context, object appliedObject) error {
	mapping, err := c.mapping(object.Object)
	if err != nil {
		return err
	}
	resource, err := c.resourceFor(mapping, object)
	if err != nil {
		return err
	}
	if object.Object.GetName() == "" && object.Object.GetGenerateName() != "" {
		_, err = resource.Create(ctx, object.Object, metav1.CreateOptions{FieldManager: fieldManager, FieldValidation: "Strict"})
		return err
	}
	body, err := json.Marshal(object.Object)
	if err != nil {
		return err
	}
	force := true
	_, err = resource.Patch(ctx, object.Object.GetName(), types.ApplyPatchType, body,
		metav1.PatchOptions{FieldManager: fieldManager, Force: &force, FieldValidation: "Strict"})
	return err
}

func (c cluster) mapping(object *unstructured.Unstructured) (*meta.RESTMapping, error) {
	gvk := object.GroupVersionKind()
	return c.mapper.RESTMapping(gvk.GroupKind(), gvk.Version)
}

// resourceFor places a namespaced object without a namespace in its applier's,
// refuses it when that has none, as Flux does, and strips a namespace from a
// cluster-scoped object.
func (c cluster) resourceFor(mapping *meta.RESTMapping, object appliedObject) (dynamic.ResourceInterface, error) {
	if mapping.Scope.Name() != meta.RESTScopeNameNamespace {
		object.Object.SetNamespace("")
		return c.client.Resource(mapping.Resource), nil
	}
	if object.Object.GetNamespace() == "" {
		object.Object.SetNamespace(object.Applier.Namespace)
	}
	if object.Object.GetNamespace() == "" {
		return nil, errors.New("namespace not specified")
	}
	return c.client.Resource(mapping.Resource).Namespace(object.Object.GetNamespace()), nil
}

func orDefault(value, fallback string) string {
	if value == "" {
		return fallback
	}
	return value
}

func (c cluster) awaitEstablished(ctx context.Context, crds []appliedObject) []Refusal {
	var refusals []Refusal
	for _, crd := range crds {
		if err := c.awaitCRD(ctx, crd.Object.GetName()); err != nil {
			refusals = append(refusals, Refusal{Object: refOf(crd), Message: "not established: " + err.Error()})
		}
	}
	return refusals
}

func (c cluster) awaitCRD(ctx context.Context, name string) error {
	crds := c.client.Resource(crdResource)
	return wait.PollUntilContextTimeout(ctx, 100*time.Millisecond, 30*time.Second, true,
		func(ctx context.Context) (bool, error) {
			crd, err := crds.Get(ctx, name, metav1.GetOptions{})
			if apierrors.IsNotFound(err) {
				return false, errors.New("never created")
			}
			return err == nil && established(crd), err
		})
}

func established(crd *unstructured.Unstructured) bool {
	conditions, _, _ := unstructured.NestedSlice(crd.Object, "status", "conditions")
	return slices.ContainsFunc(conditions, func(condition any) bool {
		fields, _ := condition.(map[string]any)
		return fields["type"] == "Established" && fields["status"] == "True"
	})
}

// createNamespaces does what install.createNamespace does: create the
// release's namespace before its objects.
func (c cluster) createNamespaces(ctx context.Context, appliers []renderedApplier) []Refusal {
	var refusals []Refusal
	for _, applier := range appliers {
		if !applier.CreateNamespace {
			continue
		}
		if err := c.createNamespace(ctx, applier.Namespace); err != nil {
			refusals = append(refusals, Refusal{Object: ObjectRef{Applier: applier.Name, Kind: "Namespace", Name: applier.Namespace}, Message: err.Error()})
		}
	}
	return refusals
}

func (c cluster) createNamespace(ctx context.Context, name string) error {
	namespace := &unstructured.Unstructured{Object: map[string]any{
		"apiVersion": "v1", "kind": "Namespace", "metadata": map[string]any{"name": name}}}
	_, err := c.client.Resource(corev1.SchemeGroupVersion.WithResource("namespaces")).
		Create(ctx, namespace, metav1.CreateOptions{FieldManager: fieldManager})
	if apierrors.IsAlreadyExists(err) {
		return nil
	}
	return err
}

func refOf(object appliedObject) ObjectRef {
	gvk := object.Object.GroupVersionKind()
	return ObjectRef{Applier: object.Applier.Name, Group: gvk.Group, Kind: gvk.Kind,
		Namespace: object.Object.GetNamespace(), Name: orDefault(object.Object.GetName(), object.Object.GetGenerateName())}
}

// readRuntimeCRDs reads the checked-in runtime-CRD list; without the file
// there are none.
func readRuntimeCRDs() ([]RuntimeCRD, error) {
	content, err := os.ReadFile(runtimeCRDsPath)
	if errors.Is(err, os.ErrNotExist) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	var list []RuntimeCRD
	return list, yaml.UnmarshalStrict(content, &list)
}
