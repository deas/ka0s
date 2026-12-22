# Flux is installed and self-managed by the Flux Operator, not `flux bootstrap`

Status: accepted (2026-12-21), implemented (2026-12-22, sibling-alignment 05). Duplicated from
`flux-conductr`'s ADR 0002 so ka0s and its Flux sibling install Flux the same
way.

OpenTofu `helm_release`s the `flux-operator` chart and applies the
`FluxInstance` read from git. From then on Flux manages itself through that
`FluxInstance`: exact `spec.distribution.version` (a Shared Component, pinned
to `flux-conductr`'s), components, sync source (the Git Server and Tracked
Branch), and patches in `spec.kustomize.patches`. It works the same against
the in-cluster Gitea as against GitHub.

## Considered Options

- `flux bootstrap` / the unpinned `deas/terraform-modules//flux` module with
  generated `gotk-components.yaml` and `gotk-sync.yaml` (the status quo):
  rejected, generated files, a GitHub-centric install path, and that module
  is what forces two kubectl providers into `tf/`.
- The `fluxcd/flux` provider's `flux_bootstrap_git`: closer to upstream, but
  still writes `gotk-*` files into the repo.

## Consequences

- `gotk-components.yaml`, `gotk-sync.yaml`, the "do not hand-edit" rule and
  `tools/flux-bootstrap.sh` + `tools/flux-env.sh` go away. A Flux upgrade is
  one exact-version edit a human makes, in step with `flux-conductr`.
- Self-management no longer relies on `envs/<env>/` lacking a
  `kustomization.yaml`.
- `local-proxy`'s proxy env and `ca-certs` mount for the controllers move into
  `FluxInstance.spec.kustomize.patches`.
- The Flux version moves from 2.9.3 to `flux-conductr`'s (2.10.2 at the time
  of writing).
