---
id: KAOS-18
title: >-
  networking 07: Istio's chart repository and image registry moved off Google
  Cloud
status: done
assignee: []
created_date: '2027-01-01T12:32:16Z'
updated_date: '2027-01-01T12:32:19Z'
field_updated_at:
  content: '2027-01-01T12:32:19.836Z'
labels: []
milestone: m-4
dependencies: []
type: task
ordinal: 18000
workflow_history:
  - at: '2027-01-01T12:32:16Z'
    status: done
  - at: '2027-01-01T12:32:19Z'
    checked: {ac: [1, 2, 3]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Istio moved its hosting to AWS on 2026-12-16
(<https://istio.io/latest/blog/2026/retirement-of-gcp>).
`https://istio-release.storage.googleapis.com/charts`, `gcr.io/istio-release` and
`registry.istio.io/release` now answer `403 Forbidden`. On a fresh cluster the
`istio` HelmRepository never became Ready, so `infra-sources` timed out and every
Kustomization that depends on it, which is nearly all of them, stayed blocked.

The charts now live at `https://blob.istio.io/istio-release/charts` (OCI:
`ghcr.io/istio/release/charts`) and the images at `docker.io/istio`. The 1.30
charts still default `global.hub` to `registry.istio.io/release`, so the hub has
to be set as well.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 The `istio` HelmRepository points at `blob.istio.io`
- [x] #2 istiod sets `global.hub: docker.io/istio`
- [x] #3 Istio reconciles on a fresh cluster (2026-12-22: `infra-sources`, `infra-istio` and `infra-istio-ingress` Ready at `fd69261`)
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:19Z

---

2026-12-22: Found during the sibling-alignment 16/07 verification run. The
`*-helm-403` raw-manifest workarounds that sibling-alignment 03 deleted were for an
older, unrelated 403 and were never wired into any Env. This fix replaces them.

---
<!-- COMMENTS:END -->
