# Clean up duplicate and orphaned manifests

Status: done
Blocked by: none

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

## Comments

2026-12-22: Narrowed. The duplicate `apps/infra/istio/namespace.yaml` was deleted in
sibling-alignment 03 (`kustomize build apps/infra/istio` unchanged). Only
`flavours/resilient/db.yaml` is left, and it belongs with chaos-hub 05, which is
about what the resilient flavour should actually be.

2026-12-23 — Done: `flavours/resilient/db.yaml` deleted with chaos-hub 05;
`kustomize build apps/apps/sock-shop/flavours/resilient` does not read it.
