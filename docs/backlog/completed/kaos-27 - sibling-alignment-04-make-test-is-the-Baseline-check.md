---
id: KAOS-27
title: 'sibling-alignment 04: make test is the Baseline check'
status: done
assignee: []
created_date: '2027-01-01T12:32:16Z'
updated_date: '2027-01-01T12:32:20Z'
field_updated_at:
  content: '2027-01-01T12:32:20.625Z'
labels: []
milestone: m-7
dependencies:
  - KAOS-25
documentation:
  - docs/plans/sibling-alignment/spec.md
type: task
ordinal: 27000
workflow_history:
  - at: '2027-01-01T12:32:16Z'
    status: done
  - at: '2027-01-01T12:32:20Z'
    checked: {ac: [1, 2, 3, 4]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
`make test` gives a verdict on the Baseline against the running cluster, as
in both siblings: `flux-conductr`'s Go/Ginkgo suite ported, every
`Kustomization`, `HelmRelease` and source Ready, no alert firing except
`Watchdog`. The verdict logic is pure and unit-tested; `pr.yml` runs
`make test-unit`. The Chaos Infrastructure and ChaosHub assertions come in 10.
Whatever fails on today's cluster is recorded under Comments as findings, not
fixed here.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 `make test` runs against `kind-<cluster>` and prints a pass/fail verdict naming each failing object or alert
- [x] #2 `make test-unit` passes and runs in `pr.yml`
- [x] #3 Findings from a run on a fresh `make cluster-up` are under Comments
- [x] #4 ci-testing 01 is `done`; README and AGENTS.md list `make test` as the Baseline check
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:20Z

---

2026-12-22: Done. `test/`, `go.mod` and `go.sum` are flux-conductr's, verbatim except
the module path and the default context (`kind-ka0s`). `KIND_CLUSTER` comes from the
`ENV`'s `kind_cluster_name` in `tf/<ENV>.tfvars`, so `make test ENV=local-proxy` checks
`kind-ka0s-proxy`. `make test-unit` passes (23 specs) and runs in `pr.yml`; the
workflows now use flux-conductr's action versions.

Findings from a fresh `make cluster-up` on a host with kernel 7.3 and a dual-stack
docker `kind` network, syncing the then-pushed `wip`:

1. `make cluster-up` never initialised `tf/` on a fresh clone. Fixed here, as in
   flux-conductr: `apply` depends on `.terraform` (`tofu init`), and `cluster-up`
   makes it before `tofu workspace select`.
2. MetalLB's IPAM fails on the dual-stack network (networking 04). Fixed by 07.
   Worked around for this run with `tofu apply -var metallb=false`.
3. **cilium 1.19.6 crashes on this kernel**: `failed to probe helper ...
   FnSetRetval for program type CGroupSock`. The node never becomes Ready, so
   Flux, CoreDNS and everything else stay Pending. The siblings' cilium 1.20.6
   runs on the same host. Fixed by 16, likely.
4. `make test` failed after the settle timeout with `reading Prometheus alerts:
   want exactly one Service labelled operated-prometheus=true, found 0`. The
   check is right, but when the alert read fails it reports only that error, not
   the not-Ready Flux objects too. That behaviour is flux-conductr's; improve it
   there first if wanted.

Nothing past cilium could be observed, so a fuller list waits for 16 and 07.
Until both are done, no ticket can be verified with `make test` on this host.

---
<!-- COMMENTS:END -->
