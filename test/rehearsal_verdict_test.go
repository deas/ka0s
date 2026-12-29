package test

import (
	. "github.com/onsi/ginkgo/v2"
	. "github.com/onsi/gomega"
)

var tracingPolicy = ObjectRef{Applier: "Kustomization flux-system/policies", Group: "cilium.io", Kind: "TracingPolicy", Name: "file-access"}

var tetragonRegistered = RuntimeCRD{Group: "cilium.io", Kind: "TracingPolicy", Reason: "registered by the Tetragon operator"}

var _ = Describe("Sync Rehearsal verdict", Label("unit"), func() {
	DescribeTable("evaluates an apply",
		func(result RehearsalResult, list []RuntimeCRD, verdict RehearsalVerdict) {
			Expect(EvaluateRehearsal(result, list)).To(Equal(verdict))
		},
		Entry("nothing refused and nothing uncovered passes",
			RehearsalResult{}, nil, RehearsalVerdict{Passed: true}),
		Entry("a refusal names the applier and the object",
			RehearsalResult{Refusals: []Refusal{{
				Object:  ObjectRef{Applier: "HelmRelease monitoring/loki", Group: "apps", Kind: "Deployment", Namespace: "monitoring", Name: "gateway"},
				Message: `.spec.replica: field not declared in schema`}}},
			nil,
			RehearsalVerdict{Failures: []string{
				`HelmRelease monitoring/loki: apps/Deployment monitoring/gateway refused: .spec.replica: field not declared in schema`}}),
		Entry("a core object is named without a group",
			RehearsalResult{Refusals: []Refusal{{
				Object:  ObjectRef{Applier: "Kustomization flux-system/apps-acme", Kind: "ConfigMap", Namespace: "acme", Name: "settings"},
				Message: `namespaces "acme" not found`}}},
			nil,
			RehearsalVerdict{Failures: []string{
				`Kustomization flux-system/apps-acme: ConfigMap acme/settings refused: namespaces "acme" not found`}}),
		Entry("a CR without a CRD fails when the list does not name it",
			RehearsalResult{Uncovered: []ObjectRef{tracingPolicy}}, nil,
			RehearsalVerdict{Failures: []string{
				"Kustomization flux-system/policies: cilium.io/TracingPolicy file-access has no CRD in any render and cilium.io/TracingPolicy is not on the runtime-CRD list"}}),
		Entry("a CR the list covers is reported not checked",
			RehearsalResult{Uncovered: []ObjectRef{tracingPolicy}}, []RuntimeCRD{tetragonRegistered},
			RehearsalVerdict{Passed: true, NotChecked: []string{
				"Kustomization flux-system/policies: cilium.io/TracingPolicy file-access not checked: registered by the Tetragon operator"}}),
		Entry("a list entry no CR uses fails",
			RehearsalResult{}, []RuntimeCRD{tetragonRegistered},
			RehearsalVerdict{Failures: []string{
				"runtime-CRD list names cilium.io/TracingPolicy, but no CR without a rendered CRD uses it"}}),
	)
})
