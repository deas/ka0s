package test

import (
	"k8s.io/apimachinery/pkg/apis/meta/v1/unstructured"

	. "github.com/onsi/ginkgo/v2"
	. "github.com/onsi/gomega"
)

const (
	gitServer = "https://git.example/repo.git"
	oldCommit = "aaaaaaa1"
	newCommit = "bbbbbbb1"
)

type fields = map[string]interface{}

func observed(kind string, spec, status fields) fluxObject {
	status["observedGeneration"] = int64(2)
	return fluxObject{kind: kind, object: unstructured.Unstructured{Object: fields{
		"metadata": fields{"namespace": "flux-system", "name": "flux-system", "generation": int64(2)},
		"spec":     spec,
		"status":   status,
	}}}
}

func gitRepository(ref fields, commit string) fluxObject {
	return observed("GitRepository", fields{"url": gitServer, "ref": ref},
		fields{"artifact": fields{"revision": "main@sha1:" + commit}})
}

func kustomizationAt(commit string) fluxObject {
	return observed("Kustomization", fields{"sourceRef": fields{"kind": "GitRepository", "name": "flux-system"}},
		fields{"lastAppliedRevision": "main@sha1:" + commit})
}

func unreconciled(flux fluxObject) fluxObject {
	flux.object.SetGeneration(3)
	return flux
}

var _ = Describe("Flux object revisions", Label("unit"), func() {
	pushed := Revisions{
		heads:     map[branchRef]string{{url: gitServer, ref: "refs/heads/main"}: newCommit},
		artifacts: map[string]string{"GitRepository/flux-system/flux-system": "main@sha1:" + newCommit},
	}

	DescribeTable("say what an object is behind",
		func(flux fluxObject, want string) {
			Expect(behind(flux, pushed)).To(Equal(want))
		},
		Entry("a source on the pushed commit is not", gitRepository(fields{"branch": "main"}, newCommit), ""),
		Entry("a source that has not fetched the push, by branch", gitRepository(fields{"branch": "main"}, oldCommit),
			"fetched aaaaaaa, the Git Server has bbbbbbb"),
		Entry("a source that has not fetched the push, by ref name", gitRepository(fields{"name": "refs/heads/main"}, oldCommit),
			"fetched aaaaaaa, the Git Server has bbbbbbb"),
		Entry("a source pinned to a tag is not", gitRepository(fields{"tag": "v1.0.0+podinfo"}, oldCommit), ""),
		Entry("a Kustomization on its source's commit is not", kustomizationAt(newCommit), ""),
		Entry("a Kustomization that has not applied its source's commit", kustomizationAt(oldCommit),
			"applied aaaaaaa, its source has bbbbbbb"),
		Entry("an object whose new spec Flux has not seen", unreconciled(observed("HelmRelease", fields{}, fields{})),
			"its latest spec is not reconciled yet"),
	)

	It("are read through tools/gitea only for the in-cluster Gitea", func() {
		inCluster := branchRef{url: "http://gitea-http.gitea.svc.cluster.local:3000/a/b.git", ref: "refs/heads/main"}
		Expect(lsRemote(inCluster)[0]).To(Equal("tools/gitea"))
		Expect(lsRemote(branchRef{url: gitServer, ref: "refs/heads/main"})[0]).To(Equal("git"))
	})
})
