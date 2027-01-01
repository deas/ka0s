---
id: KAOS-44
title: 'sibling-alignment 21: Astronomy Shop as a Trial'
status: done
assignee: []
created_date: '2027-01-01T12:32:17Z'
updated_date: '2027-01-01T12:32:22Z'
field_updated_at:
  content: '2027-01-01T12:32:22.520Z'
labels: []
milestone: m-7
dependencies:
  - KAOS-31
  - KAOS-33
documentation:
  - docs/plans/sibling-alignment/spec.md
type: task
ordinal: 44000
workflow_history:
  - at: '2027-01-01T12:32:17Z'
    status: done
  - at: '2027-01-01T12:32:22Z'
    checked: {ac: [1, 2, 3]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Type: Trial

Sock Shop is deprecated upstream. The OpenTelemetry Astronomy Shop is
evaluated beside it as a possible successor target: resource fit on one kind
node, mesh compatibility, and one Experiment against it. Sock-shop stays the
target until this Ticket's answer is decided by a human.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Astronomy Shop runs on the kind cluster and comes up with every cold rebuild (if it does not fit one node, the `## Answer` says so instead)
- [x] #2 One Experiment runs against it and its probes give a verdict
- [x] #3 An `## Answer` compares effort, resources and what it shows; the decision goes to the Backlog
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:22Z

---

### Answer

The OpenTelemetry Astronomy Shop (`opentelemetry-demo` chart 0.43.1, app 3.2.0)
runs on the one kind node beside everything else, meshed, as
`apps/apps/astronomy-shop` (Kustomization `astronomy-shop`). It came up Ready
on a cold rebuild, and `make test` passed with it.

| | sock-shop | Astronomy Shop |
| --- | --- | --- |
| Upstream | deprecated | maintained (OpenTelemetry), monthly releases |
| Deployed by | the Experiment, per run (`app-manifest/`) | Flux, always on (a HelmRelease) |
| Workloads | 14 Deployments | 22 Deployments + 1 DaemonSet (collector) |
| Memory, measured | not measured (mostly no limits set) | ~4.0 GiB, 1.9 CPU (load-generator 0.8 GiB, kafka 0.6 GiB) |
| Load | Locust (ka0s's loadtest) | its own Locust load-generator |
| Kiali graph | HTTP between services | every edge, but app-to-app mostly as `tcp`: its Service ports are not named for Istio's protocol detection |
| Traces | none (Zipkin unused) | every service emits OTLP; here only to the collector's `debug` (Tempo is 20) |
| Effort to add | — | small: one HelmRelease with its Jaeger, Grafana, Prometheus, OpenSearch and LLM add-ons (agent, chatbot, mcp) off |

The Experiment (`assets/litmus/astronomy-shop-pod-delete.yaml`, a standalone
ChaosEngine, not hub content): pod-delete on `product-catalog` with a
continuous httpProbe on `frontend-proxy:8080/api/products`. Verdict **Fail**:
200 before the fault, 500 while the single replica was gone, as with
sock-shop's weak flavour. So the target shows a real Steady State breach.

What it shows that sock-shop does not: traces from every service once Tempo
lands (20), Kafka and a feature-flag service (flagd) as fault targets, and a
maintained codebase. Costs: about 4 GiB of memory, always on, where sock-shop runs only during an Experiment; Kiali sees less at L7
unless its ports get `appProtocol`, and porting the sock-shop Experiment's
four faults and their probes. fraud-detection restarted 4 times at start-up
(waiting for Kafka) before settling.

The decision (successor, keep both, or drop) is in the Backlog.

---

author: before the conversion
created: 2027-01-01T12:32:22Z

---

2026-12-22 — acceptance follows the Trial definition adopted from
argocd-conductr (commit 9651e4f): a Trial comes up with every cold rebuild.

2026-12-23 — Off the cluster until Tempo lands (20), the user's choice: its
main advantage over sock-shop, traces from every service, cannot show before
then, while it costs about 4 GiB always on. Its Kustomization is gone from
both envs; `apps/apps/astronomy-shop`, the `open-telemetry` HelmRepository and
the Experiment in `assets/litmus/` stay. To bring it back, restore the
`astronomy-shop` Kustomization (in `e80f9e5`'s `envs/*/apps.yaml`).

---
<!-- COMMENTS:END -->
