# 20 — Tempo replaces Zipkin and Jaeger

Status: ready-for-agent
Blocked by: 12, 19

An Experiment run can be followed as traces: Istio sends spans to Tempo,
and Grafana and Kiali read them. Zipkin and the unreferenced Jaeger go. The
result is evidence for the siblings' shared tracing Tickets
(`argocd-conductr` observability 04, `flux-conductr` observability 06),
linked from here; Tempo becomes a Shared Component if they choose it.

## Acceptance

- [ ] Traces of a sock-shop request show in Grafana and in Kiali
- [ ] No Zipkin or Jaeger resource remains; `make test` passes
- [ ] observability 03 is `done`; both sibling Tickets have a comment linking here
