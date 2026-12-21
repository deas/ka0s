# Clean up duplicate and orphaned manifests

Status: needs-triage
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
