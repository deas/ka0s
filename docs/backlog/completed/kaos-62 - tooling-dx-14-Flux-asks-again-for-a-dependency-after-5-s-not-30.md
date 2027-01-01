---
id: KAOS-62
title: 'tooling-dx 14: Flux asks again for a dependency after 5 s, not 30'
status: done
assignee: []
created_date: '2027-01-01T12:32:18Z'
updated_date: '2027-01-01T12:32:24Z'
field_updated_at:
  content: '2027-01-01T12:32:24.037Z'
labels: []
milestone: m-9
dependencies: []
type: task
ordinal: 62000
workflow_history:
  - at: '2027-01-01T12:32:18Z'
    status: done
  - at: '2027-01-01T12:32:23Z'
    checked: {ac: [1, 2]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
A pushed change took 108 s to reach Locust (the first
`assets/change-loop.cast`, 2026-12-29): `loadtest` is four levels deep in `dependsOn`, and at each level
kustomize-controller waited for its default 30 s dependency retry.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Both `FluxInstance`s pass `--requeue-dependency=5s` to kustomize-controller, and to no other controller.
- [x] #2 Measured: the Change loop recorded again, the README's caption updated.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:24Z

---

2026-12-29 — `flux-conductr` gets the same patch, its tooling-dx 09 (branch
`feature-faster-dependency-retry`).

2026-12-29 — Measured on a cold cluster: 28 s instead of 108, about 10 of them
Locust adding a user a second. The siblings' clusters ran during the first
measurement and not during this one. The bring-up hardly changed: 11:06,
before 11:28; pulling images and starting pods dominate it.

---
<!-- COMMENTS:END -->
