# 05 — Flux Operator instead of flux bootstrap

Status: done
Blocked by: 04

Flux is installed by OpenTofu as the `flux-operator` chart plus a
`FluxInstance` read from git, then manages itself (ADR 0002). Flux is at
`flux-conductr`'s version (2.10.2 at filing). The generated `gotk-*` files,
the unpinned Flux module, `flux-bootstrap.sh` and `flux-env.sh` go.
`local-proxy`'s Flux proxy env and CA mount move into
`FluxInstance.spec.kustomize.patches`. Check whether this ends the second
kubectl provider (tooling-dx 05).

## Acceptance

- [x] A fresh `make cluster-up` reaches the same `make test` verdict as before
- [x] No `gotk-*` file remains; a Flux upgrade is one version edit in git
- [x] `local-proxy` renders with its patches in the `FluxInstance`
- [x] tooling-dx 05 is updated with the outcome; AGENTS.md's Flux sections are rewritten

## Comments

2026-12-22 — done (`d5571c2`, `687264b`). Two fresh `make cluster-up` runs on
kind-ka0s, the second all green: the `FluxInstance` is Ready at
`v2.10.2`, the operator's own HelmRelease (`0.65.0+<digest>`) is Ready from
git, every Kustomization and HelmRelease is Ready, and `make test` passes.

- The first run found a new break: Loki's bundled Grafana Agent Operator
  installed old prometheus-operator CRDs before kube-prometheus-stack, and
  Flux 2.10's Helm 4 server-side apply then rejected its ServiceMonitors
  (`.spec.endpoints[0].enableHttp2: field not declared in schema`). Loki's
  self monitoring, the agent operator and the chart's Helm test are off now;
  kube-prometheus-stack owns the CRDs.
- `local-proxy` renders: its `FluxInstance` carries the proxy env and the
  `ca-certs` mount as `spec.kustomize.patches`; `var.bootstrap_path` is applied
  before it. Not run against a proxy (that Env has no Baseline).
- The SSH deploy key and `additional_keys` inputs went with the flux module;
  nothing reads `make gen-keys`'s key any more. SOPS (08) decides on the key
  tooling.
- tooling-dx 05 is done: one kubectl provider (alekc) remains.
