---
id: KAOS-48
title: 'sock-shop 02: Recover the chaos ''enabled'' panel in the sock-shop dashboard'
status: done
assignee: []
created_date: '2027-01-01T12:32:17Z'
updated_date: '2027-01-01T12:32:22Z'
field_updated_at:
  content: '2027-01-01T12:32:22.956Z'
labels: []
milestone: m-8
dependencies: []
type: task
ordinal: 48000
workflow_history:
  - at: '2027-01-01T12:32:17Z'
    status: done
  - at: '2027-01-01T12:32:22Z'
    checked: {ac: [1, 2, 3]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The sock-shop dashboard used to surface whether chaos was currently active. That
panel no longer works and needs re-wiring - most likely against the
chaos-exporter metrics, which are scraped via
`apps/apps/litmus/service-monitor-chaos-exporter.yaml`.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 No sock-shop dashboard queries `heptio_eventrouter_*` (eventrouter is gone, observability 01).
- [x] #2 The chaos-period series (the "Chaos Experiments" panel and the "Chaos Period" overlays on the Orders panels, in both dashboards) are `sum(litmuschaos_awaited_experiments{fault_name="<fault>"}) or on() vector(0)`: 1 while a fault's ChaosResult verdict is Awaited, else 0.
- [x] #3 `configmap-dashboards-sock-shop.yaml` is regenerated and keeps its `grafana_dashboard` label.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:22Z

---

- @claude (2026-12-24): Triaged `ready-for-agent` by the human, done as a
  cheap fix. The metric and its `fault_name` label are from chaos-exporter's
  `controller/types.go` (the cluster runs 3.30.0), and a ChaosResult counts
  as awaited until it has a verdict (`collect-data.go`). On the running
  cluster the new query evaluates to 0; the exporter has no `litmuschaos_*`
  series yet because no Experiment has run since the rebuild, so the panel
  was not seen going to 1 during a run.
- @claude (2026-12-24): Proven live. A sock-shop Experiment run from
  `main` (pushed to Gitea, started with `kubectl`, see
  [chaoshub.md](../../chaoshub.md)) took the new query from 0 to 1 while
  `pod-cpu-hog` injected (13:04:44–13:06:16) and back to 0 after; every
  fault's `litmuschaos_awaited_experiments` series appeared and ended at 0.

---
<!-- COMMENTS:END -->
