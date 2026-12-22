# Istio's chart repository and image registry moved off Google Cloud

Status: done
Blocked by: none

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

## Acceptance

- [x] The `istio` HelmRepository points at `blob.istio.io`
- [x] istiod sets `global.hub: docker.io/istio`
- [x] Istio reconciles on a fresh cluster (2026-12-22: `infra-sources`, `infra-istio` and `infra-istio-ingress` Ready at `fd69261`)

## Comments

2026-12-22: Found during the sibling-alignment 16/07 verification run. The
`*-helm-403` raw-manifest workarounds that sibling-alignment 03 deleted were for an
older, unrelated 403 and were never wired into any Env. This fix replaces them.
