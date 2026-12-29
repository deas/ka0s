// Package test checks a live cluster against the Baseline defined in CONTEXT.md.
package test

import (
	"fmt"
	"strings"
)

// ObjectState is what the Baseline needs to know about one Flux object: a
// Kustomization, a HelmRelease or a source.
type ObjectState struct {
	Kind, Namespace, Name string
	// Ready is the status of the Ready condition: True, False or Unknown.
	Ready, Message string
	Suspended      bool
	// Behind is what the object has yet to catch up with, empty when nothing.
	Behind string
}

// Alert is one Prometheus alert; only State "firing" counts.
type Alert struct {
	Name, State string
	Labels      map[string]string
}

// PodState is a pod that is neither Running nor Completed, and why.
type PodState struct {
	Namespace, Name, Reason string
}

// ChaosState is what ChaosCenter says about this cluster (ADR 0001): its
// Chaos Infrastructure is connected and its ChaosHub lists the repo's
// Experiments.
type ChaosState struct {
	// Error is why ChaosCenter could not be read, if it could not.
	Error           string
	InfraConnected  bool
	HubFound        bool
	HubExperiments  int
	RepoExperiments int
}

// ClusterState is the plain data the Baseline is evaluated from. StuckPods
// only explain a failure; the Baseline is Flux objects, alerts and, when
// read (always, on a cluster), Chaos.
type ClusterState struct {
	Objects   []ObjectState
	Alerts    []Alert
	Chaos     *ChaosState
	StuckPods []PodState
}

// The names the connect Job gives the Chaos Infrastructure and the ChaosHub
// (apps/apps/litmus-connect/job.yaml).
const (
	infraName = "ka0s"
	hubName   = "ka0s"
)

const allowedAlert = "Watchdog"

// identifyingLabels tell kind noise from a real defect, in report order.
var identifyingLabels = []string{"job", "namespace", "name"}

// Verdict says whether the cluster meets the Baseline and, if not, why.
type Verdict struct {
	Met     bool
	Reasons []string
}

// EvaluateBaseline turns a ClusterState into a Verdict; it never reads the cluster.
func EvaluateBaseline(cluster ClusterState) Verdict {
	reasons := append(objectReasons(cluster.Objects), alertReasons(cluster.Alerts)...)
	reasons = append(reasons, chaosReasons(cluster.Chaos)...)
	if len(reasons) == 0 {
		return Verdict{Met: true}
	}
	return Verdict{Met: false, Reasons: append(reasons, podEvidence(cluster.StuckPods)...)}
}

func objectReasons(objects []ObjectState) []string {
	if len(objects) == 0 {
		return []string{"no Flux objects found: the cluster is empty or not bootstrapped"}
	}
	var reasons []string
	for _, object := range objects {
		if !meetsBaseline(object) {
			reasons = append(reasons, describeObject(object))
		}
	}
	return reasons
}

func meetsBaseline(object ObjectState) bool {
	return object.Ready == "True" && !object.Suspended && object.Behind == ""
}

func describeObject(object ObjectState) string {
	id := fmt.Sprintf("%s %s/%s", object.Kind, object.Namespace, object.Name)
	if object.Suspended {
		return id + " is suspended"
	}
	if object.Ready == "True" {
		return id + " is behind: " + object.Behind
	}
	state := fmt.Sprintf("%s is Ready=%s", id, object.Ready)
	if object.Message == "" {
		return state
	}
	return state + ": " + object.Message
}

func alertReasons(alerts []Alert) []string {
	var reasons []string
	watchdogFiring := false
	for _, alert := range firing(alerts) {
		if alert.Name == allowedAlert {
			watchdogFiring = true
			continue
		}
		reasons = append(reasons, describeAlert(alert))
	}
	if !watchdogFiring {
		reasons = append(reasons, "alert Watchdog is not firing: the alerting pipeline is broken")
	}
	return reasons
}

func firing(alerts []Alert) []Alert {
	var result []Alert
	for _, alert := range alerts {
		if alert.State == "firing" {
			result = append(result, alert)
		}
	}
	return result
}

func describeAlert(alert Alert) string {
	var labels []string
	for _, key := range identifyingLabels {
		if value, ok := alert.Labels[key]; ok {
			labels = append(labels, key+"="+value)
		}
	}
	if len(labels) == 0 {
		return fmt.Sprintf("alert %s is firing", alert.Name)
	}
	return fmt.Sprintf("alert %s is firing (%s)", alert.Name, strings.Join(labels, ", "))
}

func chaosReasons(chaos *ChaosState) []string {
	if chaos == nil {
		return nil
	}
	if chaos.Error != "" {
		return []string{"ChaosCenter could not be read: " + chaos.Error}
	}
	var reasons []string
	if !chaos.InfraConnected {
		reasons = append(reasons, fmt.Sprintf("Chaos Infrastructure %s is not connected", infraName))
	}
	switch {
	case !chaos.HubFound:
		reasons = append(reasons, fmt.Sprintf("ChaosHub %s is not registered", hubName))
	case chaos.HubExperiments != chaos.RepoExperiments:
		reasons = append(reasons, fmt.Sprintf("ChaosHub %s lists %d Experiments, the repo has %d",
			hubName, chaos.HubExperiments, chaos.RepoExperiments))
	}
	return reasons
}

func podEvidence(pods []PodState) []string {
	var evidence []string
	for _, pod := range pods {
		evidence = append(evidence, fmt.Sprintf("evidence: pod %s/%s is stuck: %s", pod.Namespace, pod.Name, pod.Reason))
	}
	return evidence
}
