# 02 — mise is the only tool manager

Status: ready-for-agent
Blocked by: none

A fresh `make install-tools` provides every binary the docs and Makefile
assume, from `.tool-versions` alone. The nix flake and its direnv/devenv setup
go, and so does the `src/` scratch client (its `curl` equivalents in
`docs/litmus-api.md` stay). `flux2`, `sops`, `gh`, `istioctl` and Go are added
at `flux-conductr`'s exact pins where it has them (`istioctl` at ka0s's Istio
version); `litmusctl`, babashka and logcli are not carried over.

## Acceptance

- [ ] `flake.nix`, `flake.lock` and the devenv part of `.envrc` are gone; `src/` is gone
- [ ] `.tool-versions` pins flux2, sops, gh, istioctl and Go; shared tools match `flux-conductr`
- [ ] `make install-tools` on a clean machine, then every `make` target that needs a tool finds it
- [ ] README, AGENTS.md and copilot-instructions describe mise as the only path
