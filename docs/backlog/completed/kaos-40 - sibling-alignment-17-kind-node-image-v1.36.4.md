---
id: KAOS-40
title: 'sibling-alignment 17: kind node image v1.36.4'
status: done
assignee: []
created_date: '2027-01-01T12:32:17Z'
updated_date: '2027-01-01T12:32:21Z'
field_updated_at:
  content: '2027-01-01T12:32:21.985Z'
labels: []
milestone: m-7
dependencies:
  - KAOS-27
documentation:
  - docs/plans/sibling-alignment/spec.md
type: task
ordinal: 40000
workflow_history:
  - at: '2027-01-01T12:32:17Z'
    status: done
  - at: '2027-01-01T12:32:21Z'
    checked: {ac: [1, 2]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The kind node image is at `flux-conductr`'s version, which also lifts the
Kubernetes floor that held Knative at 1.21.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 A fresh cluster on v1.36.4; `make test` passes
- [x] #2 AGENTS.md's version floors are updated; knative 01 notes the blocker is gone
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:21Z

---

2026-12-22 — Done in `dfd4224`. The node runs v1.36.4, all Kustomizations are
Ready, and `make test` passed (29 of 29) 24 minutes after bring-up, on the same
fresh cluster as 18 and 19.

---
<!-- COMMENTS:END -->
