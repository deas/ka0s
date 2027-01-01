---
id: KAOS-41
title: 'sibling-alignment 18: metrics-server 3.14.0'
status: done
assignee: []
created_date: '2027-01-01T12:32:17Z'
updated_date: '2027-01-01T12:32:22Z'
field_updated_at:
  content: '2027-01-01T12:32:22.093Z'
labels: []
milestone: m-7
dependencies:
  - KAOS-27
documentation:
  - docs/plans/sibling-alignment/spec.md
type: task
ordinal: 41000
workflow_history:
  - at: '2027-01-01T12:32:17Z'
    status: done
  - at: '2027-01-01T12:32:22Z'
    checked: {ac: [1]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
metrics-server is at `flux-conductr`'s version.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 metrics-server 3.14.0 on a fresh cluster; `make test` passes
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:22Z

---

2026-12-22 — Done in `47a5c0d`. It was commented out before, so it now gets
deployed for the first time. As in flux-conductr, it is its own component
(`apps/infra/metrics-server`, Kustomization `infra-metrics-server`, which
depends on `infra-observability`). `kubectl top nodes` answers, and `make
install-metrics-server` is gone.

---
<!-- COMMENTS:END -->
