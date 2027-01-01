---
id: KAOS-56
title: >-
  tooling-dx 08: tofu plan fails once Flux has upgraded the flux-operator
  release
status: done
assignee: []
created_date: '2027-01-01T12:32:18Z'
updated_date: '2027-01-01T12:32:23Z'
field_updated_at:
  content: '2027-01-01T12:32:23.384Z'
labels: []
milestone: m-9
dependencies: []
type: task
ordinal: 56000
workflow_history:
  - at: '2027-01-01T12:32:18Z'
    status: done
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
On a cluster Flux has taken over, a read-only plan of the `local` env (workspace
`default`) fails, so re-running `make cluster-up` against it fails too:

```
Error: Error locating chart
  with helm_release.flux_operator, on main.tf line 152
Unable to locate chart oci://ghcr.io/controlplaneio-fluxcd/charts/flux-operator:
failed to perform "FetchReference" on source:
ghcr.io/controlplaneio-fluxcd/charts/flux-operator:0.65.0_dd38b3379259: not found
```

### Cause

OpenTofu installs the Flux Operator chart, then Flux upgrades the same release from
`envs/<env>/flux-system/flux-operator.yaml` (ADR 0002) and records the chart's OCI
digest in the release version, `0.65.0+dd38b3379259`. `tf/main.tf` sets
`lifecycle { ignore_changes = [version] }`, but that only skips the diff: on refresh
the helm provider still resolves the chart at the stored version, and an OCI tag
spells `+` as `_`, a tag that does not exist.

Not checked: whether `cluster-down` (destroy) or a cold `cluster-up` are affected;
a cold one has no stored release, so it should not be.

### Siblings

`flux-conductr`'s `tf/main.tf` has the same `helm_release.flux_operator` with the same
`ignore_changes`, so it very likely has the same failure. Fix it with them, or file
it there.

### Possible fixes

- Hand the release to Flux after bootstrap: drop `helm_release.flux_operator` from
  state once the `FluxInstance` is up (`removed { lifecycle { destroy = false } }`), or
  install the operator with something that does not re-resolve the chart on plan.
- Keep the release in tofu but pin Flux's `flux-operator.yaml` so it does not upgrade
  it (loses ADR 0002's "Flux owns itself").
<!-- SECTION:DESCRIPTION:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:23Z

---

2026-12-23 — Found while checking tooling-dx 03 with a read-only
`tofu plan -var-file=local.tfvars -lock=false`.

2026-12-23 — Fixed on the human's request. `helm_release.flux_operator` became
`terraform_data.flux_operator`: a local-exec that runs `helm install` of the same chart
and version only when `helm status` finds no release, so later plans resolve nothing.
A `removed { lifecycle { destroy = false } }` block drops the old release from existing
state without uninstalling it. Applied on the live `ka0s` cluster: the release stayed at
Flux's revision 2 (`0.65.0+dd38b3379259`), and a re-plan shows only the deliberate
`gitea_push` / `gitea_status_token` replacements. Not tested: a cold `cluster-up` (the
install path) and the `local-proxy` env. The helm CLI was already a prerequisite
(`.tool-versions`). flux-conductr still has the old code; nothing filed there.

2026-12-23 — Cold `make cluster-down && make cluster-up` of `local` on the human's
request: `terraform_data.flux_operator` installed chart 0.65.0 (revision 1), Flux
upgraded it to `0.65.0+dd38b3379259` (revision 2), all 14 Kustomizations and every
HelmRelease came up Ready with no failing pods, and a following `tofu plan` succeeds,
showing only the `gitea_push` / `gitea_status_token` replacements. `local-proxy` is
still untested.

---
<!-- COMMENTS:END -->
