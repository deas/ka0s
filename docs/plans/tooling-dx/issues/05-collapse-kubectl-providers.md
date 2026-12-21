# Collapse the two kubectl providers back to one

Status: needs-triage
Blocked by: none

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
