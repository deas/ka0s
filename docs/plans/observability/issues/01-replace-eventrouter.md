# Replace the archived eventrouter

Status: needs-triage
Blocked by: none

`apps/infra/observability/eventrouter.yaml` and its PodMonitor in
`apps/apps/monitoring/prometheus-operator-eventrouter.yaml` are both commented
out: `gcr.io/heptio-images/eventrouter:latest` now answers **403** for anonymous
pulls and the project (`vmware-archive/eventrouter`) is archived. This needs a
replacement, not a retag.

Candidates already stubbed in-tree:
`apps/infra/observability/release-kubernetes-event-exporter.yaml` +
`podmonitor-kubernetes-event-exporter.yaml`. The in-code TODO notes that
event-exporter/kubewatch do not integrate with Prometheus as directly.

Re-enable both files together - they are kept in sync deliberately.
