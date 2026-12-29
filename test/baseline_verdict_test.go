package test

import (
	. "github.com/onsi/ginkgo/v2"
	. "github.com/onsi/gomega"
)

func readyObject(kind, name string) ObjectState {
	return ObjectState{Kind: kind, Namespace: "flux-system", Name: name, Ready: "True"}
}

var watchdog = Alert{Name: "Watchdog", State: "firing"}

func objectsOnly(objects ...ObjectState) ClusterState {
	return ClusterState{Objects: objects, Alerts: []Alert{watchdog}}
}

func alertsOnly(alerts ...Alert) ClusterState {
	return ClusterState{Objects: []ObjectState{readyObject("Kustomization", "flux-system")}, Alerts: alerts}
}

var stuckPod = PodState{Namespace: "gitea", Name: "gitea-0", Reason: "ImagePullBackOff"}

var _ = Describe("Baseline verdict", Label("unit"), func() {
	DescribeTable("evaluates the cluster",
		func(cluster ClusterState, met bool, reasons []string) {
			verdict := EvaluateBaseline(cluster)
			Expect(verdict.Met).To(Equal(met))
			Expect(verdict.Reasons).To(Equal(reasons))
		},
		Entry("all Ready, only Watchdog firing is met",
			objectsOnly(readyObject("Kustomization", "flux-system"), readyObject("GitRepository", "flux-system")),
			true, []string(nil)),
		Entry("a not Ready object is named with its message",
			objectsOnly(ObjectState{Kind: "HelmRelease", Namespace: "gitea", Name: "gitea", Ready: "False",
				Message: "install retries exhausted"}),
			false, []string{"HelmRelease gitea/gitea is Ready=False: install retries exhausted"}),
		Entry("an object without a Ready condition yet is named",
			objectsOnly(ObjectState{Kind: "Kustomization", Namespace: "flux-system", Name: "apps", Ready: "Unknown"}),
			false, []string{"Kustomization flux-system/apps is Ready=Unknown"}),
		Entry("a suspended object is not excused, even when Ready",
			objectsOnly(ObjectState{Kind: "HelmRelease", Namespace: "monitoring", Name: "loki", Ready: "True", Suspended: true}),
			false, []string{"HelmRelease monitoring/loki is suspended"}),
		Entry("a Ready object behind its source is named",
			objectsOnly(ObjectState{Kind: "Kustomization", Namespace: "flux-system", Name: "apps", Ready: "True",
				Behind: "applied aaaaaaa, its source has bbbbbbb"}),
			false, []string{"Kustomization flux-system/apps is behind: applied aaaaaaa, its source has bbbbbbb"}),
		Entry("zero Flux objects is not met",
			objectsOnly(), false, []string{"no Flux objects found: the cluster is empty or not bootstrapped"}),
		Entry("another firing alert is named with its labels",
			alertsOnly(watchdog, Alert{Name: "TargetDown", State: "firing",
				Labels: map[string]string{"job": "kube-proxy", "namespace": "kube-system", "severity": "warning"}}),
			false, []string{"alert TargetDown is firing (job=kube-proxy, namespace=kube-system)"}),
		Entry("pending alerts are ignored",
			alertsOnly(watchdog, Alert{Name: "TargetDown", State: "pending"}), true, []string(nil)),
		Entry("a missing Watchdog is not met",
			alertsOnly(), false, []string{"alert Watchdog is not firing: the alerting pipeline is broken"}),
		Entry("a stuck pod alone does not fail a met Baseline",
			ClusterState{Objects: []ObjectState{readyObject("Kustomization", "apps")}, Alerts: []Alert{watchdog}, StuckPods: []PodState{stuckPod}},
			true, []string(nil)),
		Entry("stuck pods are listed as evidence when not met",
			ClusterState{Objects: []ObjectState{{Kind: "HelmRelease", Namespace: "gitea", Name: "gitea", Ready: "Unknown"}},
				Alerts: []Alert{watchdog}, StuckPods: []PodState{stuckPod}},
			false, []string{"HelmRelease gitea/gitea is Ready=Unknown", "evidence: pod gitea/gitea-0 is stuck: ImagePullBackOff"}),
	)
})

var connected = ChaosState{InfraConnected: true, HubFound: true, HubExperiments: 1, RepoExperiments: 1}

func chaosOnly(chaos ChaosState) ClusterState {
	return ClusterState{Objects: []ObjectState{readyObject("Kustomization", "flux-system")},
		Alerts: []Alert{watchdog}, Chaos: &chaos}
}

var _ = Describe("Baseline verdict on ChaosCenter", Label("unit"), func() {
	DescribeTable("evaluates the chaos state",
		func(chaos ChaosState, met bool, reasons []string) {
			verdict := EvaluateBaseline(chaosOnly(chaos))
			Expect(verdict.Met).To(Equal(met))
			Expect(verdict.Reasons).To(Equal(reasons))
		},
		Entry("connected, the hub lists every Experiment: met", connected, true, []string(nil)),
		Entry("an unreadable ChaosCenter is named",
			ChaosState{Error: "logging in: connection refused"},
			false, []string{"ChaosCenter could not be read: logging in: connection refused"}),
		Entry("a disconnected Chaos Infrastructure is named",
			ChaosState{HubFound: true, HubExperiments: 1, RepoExperiments: 1},
			false, []string{"Chaos Infrastructure ka0s is not connected"}),
		Entry("a missing ChaosHub is named",
			ChaosState{InfraConnected: true, RepoExperiments: 1},
			false, []string{"ChaosHub ka0s is not registered"}),
		Entry("a hub listing fewer Experiments than the repo has is named",
			ChaosState{InfraConnected: true, HubFound: true, HubExperiments: 0, RepoExperiments: 1},
			false, []string{"ChaosHub ka0s lists 0 Experiments, the repo has 1"}),
	)
})
