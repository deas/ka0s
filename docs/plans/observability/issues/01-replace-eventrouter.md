# Replace the archived eventrouter

Status: ready-for-human — waits on argocd-conductr's observability 06 (the siblings' logs pipeline)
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

## Comments

2026-12-23 — Kubernetes events are part of the siblings' logs-pipeline Tickets:
[argocd-conductr observability 06](https://github.com/deas/argocd-conductr/blob/main/docs/plans/observability/issues/06-logs-pipeline.md)
and [flux-conductr observability 08](https://github.com/deas/flux-conductr/blob/main/docs/plans/observability/issues/08-logs-pipeline.md),
both `ready-for-human`. Their shape is Alloy → Loki (chart 7.7.0, single binary,
filesystem) → Grafana, with Kubernetes events as logs, Loki and the shipper as Shared
Components at one version. flux-conductr pins the same loki 4.8.0 and promtail 6.9.3
as ka0s today. flux-conductr 08 chooses between
Alloy's Kubernetes events source and the event exporter. Decide it there; ka0s then
deletes `eventrouter.yaml`, its PodMonitor and whichever exporter stubs lose.
Suggest: `ready-for-human`, waiting on argocd-conductr observability 06.

2026-12-24 — Parked by the human: `ready-for-human`, waiting on argocd-conductr
observability 06, as suggested above.
