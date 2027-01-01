---
id: KAOS-55
title: 'tooling-dx 07: Clean up duplicate and orphaned manifests'
status: done
assignee: []
created_date: '2027-01-01T12:32:18Z'
updated_date: '2027-01-01T12:32:23Z'
field_updated_at:
  content: '2027-01-01T12:32:23.329Z'
labels: []
milestone: m-9
dependencies: []
type: task
ordinal: 55000
workflow_history:
  - at: '2027-01-01T12:32:18Z'
    status: done
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Spotted during the `apps/infra` rename, left alone to keep that change a pure
rename:

- `apps/infra/istio/namespace.yaml` is byte-identical to
  `apps/infra/istio/base/namespace.yaml` and is **not** referenced by
  `apps/infra/istio/kustomization.yaml` (the base supplies the namespace).
- `apps/apps/sock-shop/flavours/resilient/db.yaml` is not referenced by that
  overlay's `kustomization.yaml`, which only pulls in `../weak` and patches
  replicas.

Both are harmless but confusing. Confirm with a `kustomize build` diff before
deleting.
<!-- SECTION:DESCRIPTION:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:23Z

---

2026-12-22: Narrowed. The duplicate `apps/infra/istio/namespace.yaml` was deleted in
sibling-alignment 03 (`kustomize build apps/infra/istio` unchanged). Only
`flavours/resilient/db.yaml` is left, and it belongs with chaos-hub 05, which is
about what the resilient flavour should actually be.

2026-12-23 — Done: `flavours/resilient/db.yaml` deleted with chaos-hub 05;
`kustomize build apps/apps/sock-shop/flavours/resilient` does not read it.

---
<!-- COMMENTS:END -->
