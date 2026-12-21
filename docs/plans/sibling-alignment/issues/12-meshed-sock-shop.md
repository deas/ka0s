# 12 — sock-shop is meshed by default

Status: ready-for-agent
Blocked by: 10

Every Experiment run shows its target in Kiali (ADR 0003): the Experiment
deploys sock-shop with sidecars, and cilium runs with
`socketLB.hostNamespaceOnly: true` so its socket load-balancing does not bypass
them. The manual meshing target goes.

## Acceptance

- [ ] A sock-shop Experiment run passes its probes with sidecars injected
- [ ] Kiali shows the sock-shop service graph during the run
- [ ] `apply-mesh-sock-shop` is gone; `make test` passes
