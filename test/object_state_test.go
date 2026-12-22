package test

import (
	"k8s.io/apimachinery/pkg/apis/meta/v1/unstructured"

	. "github.com/onsi/ginkgo/v2"
	. "github.com/onsi/gomega"
)

func fluxObject(spec map[string]interface{}, conditions ...interface{}) unstructured.Unstructured {
	object := map[string]interface{}{
		"metadata": map[string]interface{}{"namespace": "flux-system", "name": "podinfo"},
		"spec":     spec,
		"status":   map[string]interface{}{"conditions": conditions},
	}
	return unstructured.Unstructured{Object: object}
}

func condition(kind, status, message string) map[string]interface{} {
	return map[string]interface{}{"type": kind, "status": status, "message": message}
}

var _ = Describe("Flux object state", Label("unit"), func() {
	DescribeTable("reads the Ready condition and suspension",
		func(object unstructured.Unstructured, want ObjectState) {
			Expect(objectState("HelmRelease", object)).To(Equal(want))
		},
		Entry("Ready among other conditions",
			fluxObject(map[string]interface{}{}, condition("Reconciling", "True", ""), condition("Ready", "False", "chart not found")),
			ObjectState{Kind: "HelmRelease", Namespace: "flux-system", Name: "podinfo", Ready: "False", Message: "chart not found"}),
		Entry("no conditions yet is Unknown",
			fluxObject(map[string]interface{}{}),
			ObjectState{Kind: "HelmRelease", Namespace: "flux-system", Name: "podinfo", Ready: "Unknown"}),
		Entry("suspended",
			fluxObject(map[string]interface{}{"suspend": true}, condition("Ready", "True", "")),
			ObjectState{Kind: "HelmRelease", Namespace: "flux-system", Name: "podinfo", Ready: "True", Suspended: true}),
	)

	It("skips OCI HelmRepositories, which Flux keeps no status for", func() {
		Expect(reconciled("HelmRepository", fluxObject(map[string]interface{}{"type": "oci"}))).To(BeFalse())
		Expect(reconciled("HelmRepository", fluxObject(map[string]interface{}{"type": "default"}))).To(BeTrue())
		Expect(reconciled("OCIRepository", fluxObject(map[string]interface{}{"type": "oci"}))).To(BeTrue())
	})
})
