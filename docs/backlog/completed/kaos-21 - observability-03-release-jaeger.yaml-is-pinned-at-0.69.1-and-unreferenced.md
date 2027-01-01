---
id: KAOS-21
title: 'observability 03: release-jaeger.yaml is pinned at 0.69.1 and unreferenced'
status: done
assignee: []
created_date: '2027-01-01T12:32:16Z'
updated_date: '2027-01-01T12:32:20Z'
field_updated_at:
  content: '2027-01-01T12:32:20.101Z'
labels: []
milestone: m-5
dependencies: []
type: task
ordinal: 21000
workflow_history:
  - at: '2027-01-01T12:32:16Z'
    status: done
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
`apps/infra/istio/base/release-jaeger.yaml` is not listed in any
`kustomization.yaml`, so it is dead weight that `tools/validate.sh` nonetheless
parses. Tracing currently goes through zipkin
(`apps/infra/istio/base/zipkin.yaml`).

Either wire it up on a current chart version or delete it.
<!-- SECTION:DESCRIPTION:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:20Z

---

2026-12-23 — Done: deleted, not wired up. sibling-alignment 20 replaces Zipkin
and Jaeger with Tempo, so a current Jaeger would only be removed again.
`apps/infra/sources/jaegertracing.yaml`, its HelmRepository, was commented out
of the sources and goes too; no Jaeger resource is on the cluster.
`kustomize build apps/infra/istio` and `apps/infra/sources` are unchanged in content.

---
<!-- COMMENTS:END -->
