package test

import (
	"context"
	"fmt"
	"net/url"
	"os/exec"
	"strings"

	"k8s.io/apimachinery/pkg/apis/meta/v1/unstructured"
)

// fluxObject is one Flux object as the cluster returned it.
type fluxObject struct {
	kind   string
	object unstructured.Unstructured
}

// branchRef is a branch on a Git Server, by its full ref name.
type branchRef struct {
	url, ref string
}

// Revisions are the newest ones there are to deploy.
type Revisions struct {
	// heads are the commits the Git Servers have now.
	heads map[branchRef]string
	// artifacts are what the sources fetched last, by sourceKey.
	artifacts map[string]string
}

// readRevisions asks each Git Server the sources follow a branch of for its commit.
func readRevisions(ctx context.Context, objects []fluxObject) (Revisions, error) {
	revisions := Revisions{heads: map[branchRef]string{}, artifacts: map[string]string{}}
	for _, flux := range objects {
		if artifact := nestedString(flux.object, "status", "artifact", "revision"); artifact != "" {
			revisions.artifacts[sourceKey(flux.kind, flux.object.GetNamespace(), flux.object.GetName())] = artifact
		}
		branch, follows := followedBranch(flux)
		if _, known := revisions.heads[branch]; !follows || known {
			continue
		}
		head, err := remoteHead(ctx, branch)
		if err != nil {
			return Revisions{}, err
		}
		revisions.heads[branch] = head
	}
	return revisions, nil
}

// behind says what a Flux object has yet to catch up with; empty when nothing.
// Its Ready condition does not tell: it stays True until Flux notices the change.
func behind(flux fluxObject, revisions Revisions) string {
	if observed := nestedInt(flux.object, "status", "observedGeneration"); observed < flux.object.GetGeneration() {
		return "its latest spec is not reconciled yet"
	}
	if branch, follows := followedBranch(flux); follows {
		return behindHead(nestedString(flux.object, "status", "artifact", "revision"), revisions.heads[branch])
	}
	if flux.kind == "Kustomization" {
		return behindSource(nestedString(flux.object, "status", "lastAppliedRevision"), revisions.artifacts[sourceOf(flux.object)])
	}
	return ""
}

func behindHead(fetched, head string) string {
	if commitOf(fetched) == head {
		return ""
	}
	return fmt.Sprintf("fetched %s, the Git Server has %s", shortRevision(fetched), shortRevision(head))
}

func behindSource(applied, fetched string) string {
	if applied == fetched {
		return ""
	}
	return fmt.Sprintf("applied %s, its source has %s", shortRevision(applied), shortRevision(fetched))
}

// followedBranch is the branch a GitRepository tracks; one pinned to a tag or
// commit follows none.
func followedBranch(flux fluxObject) (branchRef, bool) {
	if flux.kind != "GitRepository" {
		return branchRef{}, false
	}
	ref := nestedString(flux.object, "spec", "ref", "name")
	if branch := nestedString(flux.object, "spec", "ref", "branch"); ref == "" && branch != "" {
		ref = "refs/heads/" + branch
	}
	return branchRef{url: nestedString(flux.object, "spec", "url"), ref: ref}, strings.HasPrefix(ref, "refs/heads/")
}

func sourceOf(kustomization unstructured.Unstructured) string {
	namespace := nestedString(kustomization, "spec", "sourceRef", "namespace")
	if namespace == "" {
		namespace = kustomization.GetNamespace()
	}
	return sourceKey(nestedString(kustomization, "spec", "sourceRef", "kind"), namespace,
		nestedString(kustomization, "spec", "sourceRef", "name"))
}

func sourceKey(kind, namespace, name string) string {
	return kind + "/" + namespace + "/" + name
}

func remoteHead(ctx context.Context, branch branchRef) (string, error) {
	command := lsRemote(branch)
	cmd := exec.CommandContext(ctx, command[0], command[1:]...)
	cmd.Dir = repoRoot
	cmd.Env = append(cmd.Environ(), "GIT_TERMINAL_PROMPT=0")
	var stderr strings.Builder
	cmd.Stderr = &stderr
	output, err := cmd.Output()
	if err != nil {
		return "", fmt.Errorf("reading %s of %s: %w: %s", branch.ref, branch.url, err, strings.TrimSpace(stderr.String()))
	}
	commit, _, found := strings.Cut(string(output), "\t")
	if !found {
		return "", fmt.Errorf("%s has no %s", branch.url, branch.ref)
	}
	return commit, nil
}

// lsRemote reaches the in-cluster Gitea, whose URL resolves only in the
// cluster, through tools/gitea.
func lsRemote(branch branchRef) []string {
	command := []string{"git"}
	if parsed, err := url.Parse(branch.url); err == nil && strings.HasSuffix(parsed.Hostname(), ".svc.cluster.local") {
		command = []string{"tools/gitea", "git"}
	}
	return append(command, "ls-remote", branch.url, branch.ref)
}

// commitOf is the commit in a Flux revision such as refs/heads/main@sha1:<commit>.
func commitOf(revision string) string {
	return revision[strings.LastIndex(revision, ":")+1:]
}

func shortRevision(revision string) string {
	commit := commitOf(revision)
	if commit == "" {
		return "nothing"
	}
	return commit[:min(7, len(commit))]
}

func nestedString(object unstructured.Unstructured, fields ...string) string {
	value, _, _ := unstructured.NestedString(object.Object, fields...)
	return value
}

func nestedInt(object unstructured.Unstructured, fields ...string) int64 {
	value, _, _ := unstructured.NestedInt64(object.Object, fields...)
	return value
}
