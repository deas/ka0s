---
id: KAOS-53
title: 'tooling-dx 05: Collapse the two kubectl providers back to one'
status: done
assignee: []
created_date: '2027-01-01T12:32:18Z'
updated_date: '2027-01-01T12:32:23Z'
field_updated_at:
  content: '2027-01-01T12:32:23.223Z'
labels: []
milestone: m-9
dependencies: []
type: task
ordinal: 53000
workflow_history:
  - at: '2027-01-01T12:32:18Z'
    status: done
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
`tf/versions.tf` declares **both** `gavinbunney/kubectl` and `alekc/kubectl`.
Not a preference - `github.com/deas/terraform-modules` is pinned at `?ref=main`
and has drifted apart internally:

- `coredns`, `metallb`, `kind-metallb` require `alekc/kubectl`
- `flux` still requires `gavinbunney/kubectl`

Terraform matches provider *source*, not schema compatibility, so no single root
provider satisfies both, and an explicit `providers = {}` mapping cannot
substitute across provider types. coredns/metallb therefore inherit the alekc
config implicitly, by type.

Fix upstream (alekc is the right target - it is the maintained fork, and
argocd-conductr is already alekc-only), then collapse this to one entry. Pinning
the module `ref` to something other than `main` would also stop this class of
surprise.
<!-- SECTION:DESCRIPTION:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:23Z

---

2026-12-22 — done by sibling-alignment 05: the flux module, the only
gavinbunney/kubectl user, is gone. `tf/` has one kubectl provider (alekc), and
the coredns module is pinned to flux-conductr's ref instead of `main`.

---
<!-- COMMENTS:END -->
