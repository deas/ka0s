# 05 — Flux Operator instead of flux bootstrap

Status: ready-for-agent
Blocked by: 04

Flux is installed by OpenTofu as the `flux-operator` chart plus a
`FluxInstance` read from git, then manages itself (ADR 0002). Flux is at
`flux-conductr`'s version (2.10.2 at filing). The generated `gotk-*` files,
the unpinned Flux module, `flux-bootstrap.sh` and `flux-env.sh` go.
`local-proxy`'s Flux proxy env and CA mount move into
`FluxInstance.spec.kustomize.patches`. Check whether this ends the second
kubectl provider (tooling-dx 05).

## Acceptance

- [ ] A fresh `make cluster-up` reaches the same `make test` verdict as before
- [ ] No `gotk-*` file remains; a Flux upgrade is one version edit in git
- [ ] `local-proxy` renders with its patches in the `FluxInstance`
- [ ] tooling-dx 05 is updated with the outcome; AGENTS.md's Flux sections are rewritten
