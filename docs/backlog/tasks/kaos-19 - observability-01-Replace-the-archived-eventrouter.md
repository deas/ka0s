---
id: KAOS-19
title: 'observability 01: Replace the archived eventrouter'
status: needs-human
assignee: []
created_date: '2027-01-01T12:32:16Z'
updated_date: '2027-01-01T12:32:19Z'
field_updated_at:
  content: '2027-01-01T12:32:19.939Z'
labels: []
milestone: m-5
dependencies: []
type: task
ordinal: 19000
workflow_history:
  - at: '2027-01-01T12:32:16Z'
    status: needs-human
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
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

Status before the conversion: ready-for-human — waits on argocd-conductr's observability 06 (the siblings' logs pipeline)
<!-- SECTION:DESCRIPTION:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:19Z

---

2026-12-23 — Kubernetes events are part of the siblings' logs-pipeline Tickets:
argocd-conductr observability 06 (ARGO-35 in argocd-conductr)
and flux-conductr observability 08 (FLUX-26 in flux-conductr),
both `ready-for-human`. Their shape is Alloy → Loki (chart 7.7.0, single binary,
filesystem) → Grafana, with Kubernetes events as logs, Loki and the shipper as Shared
Components at one version. flux-conductr pins the same loki 4.8.0 and promtail 6.9.3
as ka0s today. flux-conductr 08 chooses between
Alloy's Kubernetes events source and the event exporter. Decide it there; ka0s then
deletes `eventrouter.yaml`, its PodMonitor and whichever exporter stubs lose.
Suggest: `ready-for-human`, waiting on argocd-conductr observability 06.

2026-12-24 — Parked by the human: `ready-for-human`, waiting on argocd-conductr
observability 06, as suggested above.

---
<!-- COMMENTS:END -->

## Questions & answers

<!-- SECTION:QUESTIONS:BEGIN -->
### Q1

Asked 2027-01-01T12:32:19Z by @claude

> This waits for ARGO-35 in argocd-conductr and FLUX-26 in flux-conductr (logs pipeline), which decide how Kubernetes events are collected; nothing to answer here until they are done. Once they are: may an agent do the same here and delete the eventrouter leftovers?
<!-- SECTION:QUESTIONS:END -->
