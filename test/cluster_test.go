package test

import (
	"context"
	"encoding/json"
	"fmt"
	"os"

	corev1 "k8s.io/api/core/v1"
	metav1 "k8s.io/apimachinery/pkg/apis/meta/v1"
	"k8s.io/apimachinery/pkg/apis/meta/v1/unstructured"
	"k8s.io/apimachinery/pkg/runtime/schema"
	"k8s.io/client-go/dynamic"
	"k8s.io/client-go/kubernetes"
	"k8s.io/client-go/rest"
	"k8s.io/client-go/tools/clientcmd"
)

type fluxResource struct {
	kind     string
	resource schema.GroupVersionResource
}

// fluxResources are the Flux objects the Baseline covers, in report order.
var fluxResources = []fluxResource{
	{"Kustomization", schema.GroupVersionResource{Group: "kustomize.toolkit.fluxcd.io", Version: "v1", Resource: "kustomizations"}},
	{"HelmRelease", schema.GroupVersionResource{Group: "helm.toolkit.fluxcd.io", Version: "v2", Resource: "helmreleases"}},
	{"GitRepository", schema.GroupVersionResource{Group: "source.toolkit.fluxcd.io", Version: "v1", Resource: "gitrepositories"}},
	{"OCIRepository", schema.GroupVersionResource{Group: "source.toolkit.fluxcd.io", Version: "v1", Resource: "ocirepositories"}},
	{"HelmRepository", schema.GroupVersionResource{Group: "source.toolkit.fluxcd.io", Version: "v1", Resource: "helmrepositories"}},
	{"HelmChart", schema.GroupVersionResource{Group: "source.toolkit.fluxcd.io", Version: "v1", Resource: "helmcharts"}},
	{"Bucket", schema.GroupVersionResource{Group: "source.toolkit.fluxcd.io", Version: "v1", Resource: "buckets"}},
}

// kubeContext names this repo's kind cluster (KIND_CLUSTER, default
// ka0s, the local Env), not the current context: other kind clusters share the
// kubeconfig and any of them may be current.
func kubeContext() string {
	if cluster := os.Getenv("KIND_CLUSTER"); cluster != "" {
		return "kind-" + cluster
	}
	return "kind-ka0s"
}

func restConfig() (*rest.Config, error) {
	return clientcmd.NewNonInteractiveDeferredLoadingClientConfig(
		clientcmd.NewDefaultClientConfigLoadingRules(),
		&clientcmd.ConfigOverrides{CurrentContext: kubeContext()},
	).ClientConfig()
}

func newClientset() (*kubernetes.Clientset, error) {
	config, err := restConfig()
	if err != nil {
		return nil, err
	}
	return kubernetes.NewForConfig(config)
}

func newDynamicClient() (*dynamic.DynamicClient, error) {
	config, err := restConfig()
	if err != nil {
		return nil, err
	}
	return dynamic.NewForConfig(config)
}

// The label prometheus-operator puts on the Service governing each Prometheus.
const prometheusServiceSelector = "operated-prometheus=true"

// clusterClients are the read-only API clients the Baseline check uses.
type clusterClients struct {
	dynamic dynamic.Interface
	kube    kubernetes.Interface
}

func newClusterClients() (clusterClients, error) {
	dynamicClient, err := newDynamicClient()
	if err != nil {
		return clusterClients{}, err
	}
	kube, err := newClientset()
	return clusterClients{dynamic: dynamicClient, kube: kube}, err
}

// readClusterState lists what the Baseline is evaluated from; it only reads.
func readClusterState(ctx context.Context, clients clusterClients) (ClusterState, error) {
	objects, err := readFluxObjects(ctx, clients.dynamic)
	if err != nil {
		return ClusterState{}, fmt.Errorf("listing Flux objects: %w", err)
	}
	alerts, err := readAlerts(ctx, clients.kube)
	if err != nil {
		return ClusterState{}, fmt.Errorf("reading Prometheus alerts: %w", err)
	}
	pods, err := readStuckPods(ctx, clients.kube)
	if err != nil {
		return ClusterState{}, fmt.Errorf("listing pods: %w", err)
	}
	chaos := readChaosState(ctx, clients.kube)
	return ClusterState{Objects: objects, Alerts: alerts, Chaos: &chaos, StuckPods: pods}, nil
}

func readStuckPods(ctx context.Context, kube kubernetes.Interface) ([]PodState, error) {
	pods, err := kube.CoreV1().Pods(metav1.NamespaceAll).List(ctx, metav1.ListOptions{})
	if err != nil {
		return nil, err
	}
	var stuck []PodState
	for _, pod := range pods.Items {
		if reason, isStuck := stuckReason(pod); isStuck {
			stuck = append(stuck, PodState{Namespace: pod.Namespace, Name: pod.Name, Reason: reason})
		}
	}
	return stuck, nil
}

// stuckReason says why a pod is neither Running nor Completed, if it is.
func stuckReason(pod corev1.Pod) (string, bool) {
	if waiting := firstWaitingReason(pod); waiting != "" {
		return waiting, true
	}
	switch pod.Status.Phase {
	case corev1.PodRunning, corev1.PodSucceeded:
		return "", false
	}
	if pod.Status.Reason != "" {
		return pod.Status.Reason, true
	}
	return string(pod.Status.Phase), true
}

func firstWaitingReason(pod corev1.Pod) string {
	for _, status := range pod.Status.ContainerStatuses {
		if status.State.Waiting != nil {
			return status.State.Waiting.Reason
		}
	}
	return ""
}

func findPrometheus(ctx context.Context, kube kubernetes.Interface) (corev1.Service, error) {
	services, err := kube.CoreV1().Services(metav1.NamespaceAll).
		List(ctx, metav1.ListOptions{LabelSelector: prometheusServiceSelector})
	if err != nil {
		return corev1.Service{}, err
	}
	if len(services.Items) != 1 {
		return corev1.Service{}, fmt.Errorf("want exactly one Service labelled %s, found %d",
			prometheusServiceSelector, len(services.Items))
	}
	return services.Items[0], nil
}

// readAlerts asks Prometheus through the API server's service proxy.
func readAlerts(ctx context.Context, kube kubernetes.Interface) ([]Alert, error) {
	prometheus, err := findPrometheus(ctx, kube)
	if err != nil {
		return nil, err
	}
	body, err := kube.CoreV1().Services(prometheus.Namespace).
		ProxyGet("http", prometheus.Name, prometheus.Spec.Ports[0].Name, "api/v1/alerts", nil).
		DoRaw(ctx)
	if err != nil {
		return nil, fmt.Errorf("%s/%s: %w", prometheus.Namespace, prometheus.Name, err)
	}
	return parseAlerts(body)
}

type alertsResponse struct {
	Data struct {
		Alerts []struct {
			Labels map[string]string `json:"labels"`
			State  string            `json:"state"`
		} `json:"alerts"`
	} `json:"data"`
}

func parseAlerts(body []byte) ([]Alert, error) {
	var response alertsResponse
	if err := json.Unmarshal(body, &response); err != nil {
		return nil, fmt.Errorf("parsing the alerts API response: %w", err)
	}
	alerts := make([]Alert, 0, len(response.Data.Alerts))
	for _, alert := range response.Data.Alerts {
		alerts = append(alerts, Alert{Name: alert.Labels["alertname"], State: alert.State, Labels: alert.Labels})
	}
	return alerts, nil
}

func readFluxObjects(ctx context.Context, client dynamic.Interface) ([]ObjectState, error) {
	objects, err := listFluxObjects(ctx, client)
	if err != nil {
		return nil, err
	}
	revisions, err := readRevisions(ctx, objects)
	if err != nil {
		return nil, err
	}
	var states []ObjectState
	for _, flux := range objects {
		state := objectState(flux.kind, flux.object)
		state.Behind = behind(flux, revisions)
		states = append(states, state)
	}
	return states, nil
}

func listFluxObjects(ctx context.Context, client dynamic.Interface) ([]fluxObject, error) {
	var objects []fluxObject
	for _, flux := range fluxResources {
		list, err := client.Resource(flux.resource).Namespace(metav1.NamespaceAll).List(ctx, metav1.ListOptions{})
		if err != nil {
			return nil, fmt.Errorf("%s: %w", flux.kind, err)
		}
		for _, item := range list.Items {
			if reconciled(flux.kind, item) {
				objects = append(objects, fluxObject{kind: flux.kind, object: item})
			}
		}
	}
	return objects, nil
}

// reconciled is false for OCI HelmRepositories: Flux keeps no status for them.
func reconciled(kind string, object unstructured.Unstructured) bool {
	repoType, _, _ := unstructured.NestedString(object.Object, "spec", "type")
	return !(kind == "HelmRepository" && repoType == "oci")
}

func objectState(kind string, object unstructured.Unstructured) ObjectState {
	suspended, _, _ := unstructured.NestedBool(object.Object, "spec", "suspend")
	ready, message := readyCondition(object)
	return ObjectState{
		Kind: kind, Namespace: object.GetNamespace(), Name: object.GetName(),
		Ready: ready, Message: message, Suspended: suspended,
	}
}

// readyCondition is the Ready condition's status and message, Unknown without one.
func readyCondition(object unstructured.Unstructured) (string, string) {
	conditions, _, _ := unstructured.NestedSlice(object.Object, "status", "conditions")
	for _, entry := range conditions {
		condition, _ := entry.(map[string]interface{})
		if condition["type"] == "Ready" {
			status, _ := condition["status"].(string)
			message, _ := condition["message"].(string)
			return status, message
		}
	}
	return "Unknown", ""
}
