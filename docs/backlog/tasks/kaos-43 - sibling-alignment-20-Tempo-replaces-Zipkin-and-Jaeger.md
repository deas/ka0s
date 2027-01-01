---
id: KAOS-43
title: 'sibling-alignment 20: Tempo replaces Zipkin and Jaeger'
status: needs-human
assignee: []
created_date: '2027-01-01T12:32:17Z'
updated_date: '2027-01-01T12:32:22Z'
field_updated_at:
  content: '2027-01-01T12:32:22.362Z'
labels: []
milestone: m-7
dependencies:
  - KAOS-35
  - KAOS-42
documentation:
  - docs/plans/sibling-alignment/spec.md
type: task
ordinal: 43000
workflow_history:
  - at: '2027-01-01T12:32:17Z'
    status: needs-human
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
An Experiment run can be followed as traces: Istio sends spans through the
upstream OpenTelemetry Collector to Tempo (single binary, local PVC, short
retention), and Grafana and Kiali read them. Zipkin and the unreferenced Jaeger go. The
result is evidence for the siblings' shared tracing Tickets
(`argocd-conductr` observability 04, `flux-conductr` observability 06),
linked from here. Tempo and the Collector are Shared Components: ka0s takes
the exact chart versions argocd-conductr's 04 pins, as flux-conductr's 06 does.

Status before the conversion: ready-for-human — waits on argocd-conductr's observability 04 for the chart versions
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Traces of a sock-shop request show in Grafana and in Kiali
- [ ] #2 No Zipkin or Jaeger resource remains; `make test` passes
- [ ] #3 observability 03 is `done`; both sibling Tickets have a comment linking here
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:22Z

---

2026-12-23 — The siblings decided (argocd-conductr observability 04,
2026-12-22; flux-conductr observability 06 follows it): Tempo and the upstream
OpenTelemetry Collector, Shared Components at the same exact chart versions,
pinned by argocd-conductr's 04 first. The user chose to wait for those versions
rather than pin them here, so this Ticket waits on that one, nothing built.
12 is done.

2026-12-23 — When this lands, bring the Astronomy Shop back (21's last
comment) so its traces are part of the evidence for 21's decision.

---
<!-- COMMENTS:END -->

## Questions & answers

<!-- SECTION:QUESTIONS:BEGIN -->
### Q1

Asked 2027-01-01T12:32:22Z by @claude

> This waits for ARGO-33 in argocd-conductr, which pins the Tempo and OpenTelemetry Collector versions; nothing to answer here until it is done. Once it is: may an agent port them here, at those versions?
<!-- SECTION:QUESTIONS:END -->
