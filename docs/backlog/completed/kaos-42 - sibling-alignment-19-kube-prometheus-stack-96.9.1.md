---
id: KAOS-42
title: 'sibling-alignment 19: kube-prometheus-stack 96.9.1'
status: done
assignee: []
created_date: '2027-01-01T12:32:17Z'
updated_date: '2027-01-01T12:32:22Z'
field_updated_at:
  content: '2027-01-01T12:32:22.200Z'
labels: []
milestone: m-7
dependencies:
  - KAOS-27
documentation:
  - docs/plans/sibling-alignment/spec.md
type: task
ordinal: 42000
workflow_history:
  - at: '2027-01-01T12:32:17Z'
    status: done
  - at: '2027-01-01T12:32:22Z'
    checked: {ac: [1, 2, 3]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
kube-prometheus-stack is at both siblings' version, from 45.7.1. CRDs are
upgraded the way Flux and the chart require; the sock-shop and Istio
dashboards, the alerts and every ServiceMonitor/PodMonitor still load.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 kube-prometheus-stack 96.9.1 on a fresh cluster; `make test` passes
- [x] #2 Grafana shows the sock-shop dashboards with data during an Experiment run
- [x] #3 observability 02 is updated
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:22Z

---

2026-12-22 — 10 disabled `etcdDatabaseHighFragmentationRatio` in
`release-kube-prometheus.yaml` because 45.7.1's rule lacks the 100 MiB floor.
Remove that `defaultRules.disabled` entry with the upgrade, and check `make
test` more than 15 minutes after bring-up.

2026-12-22 — Done in `d2e3e02`. CRDs: `install.crds: Create`, `upgrade.crds:
CreateReplace`, as in flux-conductr. The etcd override is removed; 24 minutes
after bring-up no alert fires except Watchdog, and `make test` passes. All 22
scrape pools are up. That includes the Flux PodMonitor, which until now lacked
`release: prometheus` and was never scraped.

The Grafana box was checked with sock-shop and the locust load deployed by
hand, not by an Experiment run: the run fails before chaos starts (see the
comment on 11). The sock-shop and Istio dashboards load, and sock-shop request
rates reach Prometheus.

---
<!-- COMMENTS:END -->
