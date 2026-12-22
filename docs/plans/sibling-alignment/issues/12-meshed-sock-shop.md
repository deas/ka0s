# 12 — sock-shop is meshed by default

Status: done
Blocked by: 10

Every Experiment run shows its target in Kiali (ADR 0003): the Experiment
deploys sock-shop with sidecars, and cilium runs with
`socketLB.hostNamespaceOnly: true` so its socket load-balancing does not bypass
them. The manual meshing target goes.

## Acceptance

- [x] A sock-shop Experiment run passes its probes with sidecars injected
- [x] Kiali shows the sock-shop service graph during the run
- [x] `apply-mesh-sock-shop` is gone; `make test` passes

## Comments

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
