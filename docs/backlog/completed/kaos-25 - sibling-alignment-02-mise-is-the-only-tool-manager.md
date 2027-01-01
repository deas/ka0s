---
id: KAOS-25
title: 'sibling-alignment 02: mise is the only tool manager'
status: done
assignee: []
created_date: '2027-01-01T12:32:16Z'
updated_date: '2027-01-01T12:32:20Z'
field_updated_at:
  content: '2027-01-01T12:32:20.418Z'
labels: []
milestone: m-7
dependencies: []
documentation:
  - docs/plans/sibling-alignment/spec.md
type: task
ordinal: 25000
workflow_history:
  - at: '2027-01-01T12:32:16Z'
    status: done
  - at: '2027-01-01T12:32:20Z'
    checked: {ac: [1, 2, 3, 4]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
A fresh `make install-tools` provides every binary the docs and Makefile
assume, from `.tool-versions` alone. The nix flake and its direnv/devenv setup
go, and so does the `src/` scratch client (its `curl` equivalents in
`docs/litmus-api.md` stay). `flux2`, `sops`, `gh`, `istioctl` and Go are added
at `flux-conductr`'s exact pins where it has them (`istioctl` at ka0s's Istio
version); `litmusctl`, babashka and logcli are not carried over.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 `flake.nix`, `flake.lock` and the devenv part of `.envrc` are gone; `src/` is gone
- [x] #2 `.tool-versions` pins flux2, sops, gh, istioctl and Go; shared tools match `flux-conductr`
- [x] #3 `make install-tools` on a clean machine, then every `make` target that needs a tool finds it
- [x] #4 README, AGENTS.md and copilot-instructions describe mise as the only path
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:20Z

---

2026-12-22: Done. Shared tools moved to flux-conductr's pins (opentofu 1.9.0 →
1.13.12, tflint 0.53.0 → 0.66.0, kubeconform 0.6.7 → 0.8.0, kustomize 5.4.3 → 5.8.3,
yq 4.44.3 → 4.55.1, helm 3.15.4 → 4.3.3) plus kubectl 1.36.8. `make fmt`, `make lint`
and `tools/validate.sh` pass on them. `litmusctl` could not be pinned: its releases
ship no GitHub binaries and `go install` refuses its `replace` directives, so
`tools/connect-chaos-infra.sh` now says where to download it, until 10 deletes the
script. No cluster was brought up for this ticket.

---
<!-- COMMENTS:END -->
