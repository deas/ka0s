# Use kustomize with remote resources in the workflow

Status: needs-triage
Blocked by: none

`app-manifest/{weak,resilient}-sock-shop.yaml` are **pre-rendered** output of the
`apps/apps/sock-shop/flavours/*` overlays, committed only because the litmus
runner image (`litmuschaos/k8s:latest`) ships neither `kustomize` nor `git`. That
means every sock-shop overlay change needs a `make render-app-manifests` and a
commit, and the two can silently diverge.

If the runner image gains `kustomize` (or we ship our own), the workflow could
build the overlay directly - or use kustomize's remote-resource support - and
`app-manifest/` could go away.
