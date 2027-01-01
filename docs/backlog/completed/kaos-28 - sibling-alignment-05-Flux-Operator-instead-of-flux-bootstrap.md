---
id: KAOS-28
title: 'sibling-alignment 05: Flux Operator instead of flux bootstrap'
status: done
assignee: []
created_date: '2027-01-01T12:32:16Z'
updated_date: '2027-01-01T12:32:20Z'
field_updated_at:
  content: '2027-01-01T12:32:20.724Z'
labels: []
milestone: m-7
dependencies:
  - KAOS-27
documentation:
  - docs/plans/sibling-alignment/spec.md
type: task
ordinal: 28000
workflow_history:
  - at: '2027-01-01T12:32:16Z'
    status: done
  - at: '2027-01-01T12:32:20Z'
    checked: {ac: [1, 2, 3, 4]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Flux is installed by OpenTofu as the `flux-operator` chart plus a
`FluxInstance` read from git, then manages itself (ADR 0002). Flux is at
`flux-conductr`'s version (2.10.2 at filing). The generated `gotk-*` files,
the unpinned Flux module, `flux-bootstrap.sh` and `flux-env.sh` go.
`local-proxy`'s Flux proxy env and CA mount move into
`FluxInstance.spec.kustomize.patches`. Check whether this ends the second
kubectl provider (tooling-dx 05).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 A fresh `make cluster-up` reaches the same `make test` verdict as before
- [x] #2 No `gotk-*` file remains; a Flux upgrade is one version edit in git
- [x] #3 `local-proxy` renders with its patches in the `FluxInstance`
- [x] #4 tooling-dx 05 is updated with the outcome; AGENTS.md's Flux sections are rewritten
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:20Z

---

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

---
<!-- COMMENTS:END -->
