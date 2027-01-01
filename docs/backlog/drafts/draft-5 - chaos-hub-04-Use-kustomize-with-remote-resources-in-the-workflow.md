---
id: DRAFT-5
title: 'chaos-hub 04: Use kustomize with remote resources in the workflow'
status: Draft
assignee: []
created_date: '2027-01-01T12:32:15Z'
labels: []
milestone: m-1
dependencies: []
type: task
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
`app-manifest/{weak,resilient}-sock-shop.yaml` are **pre-rendered** output of the
`apps/apps/sock-shop/flavours/*` overlays, committed only because the litmus
runner image (`litmuschaos/k8s:latest`) ships neither `kustomize` nor `git`. That
means every sock-shop overlay change needs a `make render-app-manifests` and a
commit, and the two can silently diverge.

If the runner image gains `kustomize` (or we ship our own), the workflow could
build the overlay directly - or use kustomize's remote-resource support - and
`app-manifest/` could go away.

### Comments before the conversion

2026-12-22 — Premise unchanged by sibling-alignment 11: the workflow still applies
the pre-rendered files, but now clones them from the Git Server (`repoURL`)
instead of GitHub, so the rendered copy must still be committed and pushed.
<!-- SECTION:DESCRIPTION:END -->
