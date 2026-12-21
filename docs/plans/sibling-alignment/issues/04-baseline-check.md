# 04 — make test is the Baseline check

Status: ready-for-agent
Blocked by: 02

`make test` gives a verdict on the Baseline against the running cluster, as
in both siblings: `flux-conductr`'s Go/Ginkgo suite ported, every
`Kustomization`, `HelmRelease` and source Ready, no alert firing except
`Watchdog`. The verdict logic is pure and unit-tested; `pr.yml` runs
`make test-unit`. The Chaos Infrastructure and ChaosHub assertions come in 10.
Whatever fails on today's cluster is recorded under Comments as findings, not
fixed here.

## Acceptance

- [ ] `make test` runs against `kind-<cluster>` and prints a pass/fail verdict naming each failing object or alert
- [ ] `make test-unit` passes and runs in `pr.yml`
- [ ] Findings from a run on a fresh `make cluster-up` are under Comments
- [ ] ci-testing 01 is `done`; README and AGENTS.md list `make test` as the Baseline check
