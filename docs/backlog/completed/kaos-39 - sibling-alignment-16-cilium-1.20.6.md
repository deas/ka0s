---
id: KAOS-39
title: 'sibling-alignment 16: cilium 1.20.6'
status: done
assignee: []
created_date: '2027-01-01T12:32:17Z'
updated_date: '2027-01-01T12:32:21Z'
field_updated_at:
  content: '2027-01-01T12:32:21.879Z'
labels: []
milestone: m-7
dependencies:
  - KAOS-27
documentation:
  - docs/plans/sibling-alignment/spec.md
type: task
ordinal: 39000
workflow_history:
  - at: '2027-01-01T12:32:17Z'
    status: done
  - at: '2027-01-01T12:32:21Z'
    checked: {ac: [1]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
cilium is at both siblings' version, in the HelmRelease that OpenTofu also
reads.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 cilium 1.20.6 on a fresh cluster; `make test` passes
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:21Z

---

2026-12-22: Bumped in `9f9f7ae`. On a fresh `make cluster-up` the tofu-installed
cilium 1.20.6 runs and the node is Ready; 1.19.6 crashed on this host's kernel 7.3
(see 04). Flux's adoption and `make test` are still to check: Flux syncs GitHub's
`wip`, which did not have this commit yet.

2026-12-22: Verified after the push. The cluster runs `cilium:v1.20.6`, every
Flux object is Ready, and `make test` passes (24 of 24 specs, the cluster spec
included). Getting there also needed networking 07 (Istio's new chart and image
hosts) and observability 04 (Loki without MinIO); both were outside breaks, not
caused by the bump.

---
<!-- COMMENTS:END -->
