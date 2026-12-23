# Move Knative to the 1.22.x operator

Status: needs-triage
Blocked by: none
Type: Trial

The operator is deliberately held at **1.21.4**. The 1.22 operator hard-fails at
startup with:

```
kubernetes version "1.33.12" is not compatible, need at least "1.34.0-0"
```

So this is gated on raising `kind_cluster_image` in `tf/variables.tf` to a 1.34+
node image first (kind v0.32.0 ships v1.34.8, v1.35.5 and v1.36.1). Flux 2.9.x
only requires >= 1.33, so there is headroom.

When bumping the operator, re-check the `kustomize.toolkit.fluxcd.io/substitute:
disabled` patch list in `apps/infra/knative/kustomization.yaml` with
`grep -n '\$' operator-*.yaml` - Flux runs postBuild envsubst in **strict** mode
and a single unescaped `$VAR` fails the whole Kustomization.

## Comments

2026-12-22 — sibling-alignment 17 raised `kind_cluster_image` to v1.36.4, so
the Kubernetes floor no longer blocks this; only the operator bump and the
substitute re-check remain.
