# 20 — Tempo replaces Zipkin and Jaeger

Status: ready-for-human — waits on argocd-conductr's observability 04 for the chart versions
Blocked by: 12, 19

An Experiment run can be followed as traces: Istio sends spans through the
upstream OpenTelemetry Collector to Tempo (single binary, local PVC, short
retention), and Grafana and Kiali read them. Zipkin and the unreferenced Jaeger go. The
result is evidence for the siblings' shared tracing Tickets
(`argocd-conductr` observability 04, `flux-conductr` observability 06),
linked from here. Tempo and the Collector are Shared Components: ka0s takes
the exact chart versions argocd-conductr's 04 pins, as flux-conductr's 06 does.

## Acceptance

- [ ] Traces of a sock-shop request show in Grafana and in Kiali
- [ ] No Zipkin or Jaeger resource remains; `make test` passes
- [ ] observability 03 is `done`; both sibling Tickets have a comment linking here

## Comments

2026-12-23 — The siblings decided (argocd-conductr observability 04,
2026-12-22; flux-conductr observability 06 follows it): Tempo and the upstream
OpenTelemetry Collector, Shared Components at the same exact chart versions,
pinned by argocd-conductr's 04 first. The user chose to wait for those versions
rather than pin them here, so this Ticket waits on that one, nothing built.
12 is done.

2026-12-23 — When this lands, bring the Astronomy Shop back (21's last
comment) so its traces are part of the evidence for 21's decision.
