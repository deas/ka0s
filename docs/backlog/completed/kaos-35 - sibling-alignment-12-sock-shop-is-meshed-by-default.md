---
id: KAOS-35
title: 'sibling-alignment 12: sock-shop is meshed by default'
status: done
assignee: []
created_date: '2027-01-01T12:32:17Z'
updated_date: '2027-01-01T12:32:21Z'
field_updated_at:
  content: '2027-01-01T12:32:21.457Z'
labels: []
milestone: m-7
dependencies:
  - KAOS-33
documentation:
  - docs/plans/sibling-alignment/spec.md
type: task
ordinal: 35000
workflow_history:
  - at: '2027-01-01T12:32:17Z'
    status: done
  - at: '2027-01-01T12:32:21Z'
    checked: {ac: [1, 2, 3]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Every Experiment run shows its target in Kiali (ADR 0003): the Experiment
deploys sock-shop with sidecars, and cilium runs with
`socketLB.hostNamespaceOnly: true` so its socket load-balancing does not bypass
them. The manual meshing target goes.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 A sock-shop Experiment run passes its probes with sidecars injected
- [x] #2 Kiali shows the sock-shop service graph during the run
- [x] #3 `apply-mesh-sock-shop` is gone; `make test` passes
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:21Z

---

**2026-12-23 — done.** The sock-shop Namespace carries `istio-injection: enabled`
(`apps/apps/sock-shop/base`, and by hand in both `app-manifest/` files, as a
re-render brings a large reordering diff and resilient's content drift,
chaos-hub 05). Cilium runs with `socketLB.hostNamespaceOnly: true` and
`rollOutCiliumPods: true`, so the agents rolled on the config change by
themselves (`Socket LB Coverage: Hostns-only`). `apply-mesh-sock-shop` is gone.

Kiali's graph was empty even for a meshed target: it looked for Prometheus at
`prometheus.istio-system`, which does not exist. It now reads
kube-prometheus-stack's, which already scraped the sidecars.

Verified on the live Gitea-mode cluster, the Workflow applied by hand as in 11:
every sock-shop pod 2/2; during the run Kiali's sock-shop graph showed
front-end → catalogue/user/carts, each service → its db (tcp), and the
Gateway (`local-istio`) and `qps-test` → front-end. The `weak` run succeeded
step by step: cpu-hog and memory-hog Pass, pod-delete Fail on the catalogue
probe (weak, as intended), network-loss Error because it selects `user-db` as
a StatefulSet that `weak` does not have (pre-existing, filed as chaos-hub 06).
A `resilient` run passed every fault's probes, network-loss included, so the
faults work through the sidecars. `make test` passes.

---
<!-- COMMENTS:END -->
