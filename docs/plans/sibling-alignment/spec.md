# Sibling alignment

ka0s's GitOps implementation aligned with `flux-conductr` and
`argocd-conductr`, while it stays a chaos-engineering environment. Decided in a
grilling session on 2026-12-21; the language is in [CONTEXT.md](../../../CONTEXT.md),
the decisions that need a why are ADRs
[0001](../../adr/0001-flux-connects-the-chaos-infrastructure.md),
[0002](../../adr/0002-flux-operator-instead-of-bootstrap.md) and
[0003](../../adr/0003-keep-istio-and-kiali.md).

## Decisions

- **Aligned** means what `flux-conductr`'s ADR 0001 says: shared language, a
  Baseline of the same shape, Shared Components at the same exact versions; not
  shared code. `flux-conductr` is the reference for GitOps mechanics,
  `argocd-conductr` where it has no answer.
- The siblings renamed their "Experiment" to **Trial**; here Experiment keeps
  its Litmus meaning.
- **Baseline**: every Flux `Kustomization`, `HelmRelease` and source Ready, a
  connected Chaos Infrastructure, the ChaosHub listing this repo's
  Experiments, and no alert except `Watchdog`. Nothing about Steady State.
  `make test` is `flux-conductr`'s suite, ported.
- **Chaos Infrastructure**: Flux connects it with an idempotent Job, which also
  registers the ChaosHub (ADR 0001). The ChaosCenter admin password is
  generated in-cluster per cluster.
- **Git**: Gitea is the default Git Server, GitHub opt-in. Flux, the ChaosHub
  and the Experiment's target all read from the Git Server. `main` is the
  Tracked Branch and the only long-lived branch, and agents work in worktrees
  (ADR [0004](../../adr/0004-main-only-branch.md), 2026-12-24; until then
  `wip` and a `.lane` file).
- **Flux** is installed by the Flux Operator (ADR 0002).
- **Layout** stays (`envs/` + `apps/infra` + `apps/apps`); `flux-conductr` has
  since adopted it.
- **Components**. Core: sources, cilium, observability, monitoring, litmus and
  the connect Job, Gitea, Istio and Kiali, Locust, Tempo. Trials: Knative
  (removed 2026-12-23: nothing used it), Doom, the OpenTelemetry Astronomy Shop. Deleted: the dormant components, the
  Istio Helm-403 workarounds, `envs/production`, MetalLB, the `istio-ingress`
  chart, and Zipkin and Jaeger once Tempo works.
- **Mesh** (ADR 0003): sock-shop is meshed by default; Istio is the Gateway API
  implementation, one listener per UI; cloud-provider-kind replaces MetalLB.
- **Versions**: latest stable, exact pins, Shared Components at the siblings'
  versions, a bump in one repo files a Ticket in the others; ka0s is the
  reference for litmus.
- **Tracker**: `docs/plans/` for Plans and `docs/backlog/` for Tickets, as the
  siblings (2027-01-01; until then `issues/` folders and a `docs/TODO.md`
  Backlog). This Plan's Tickets have the milestone `sibling-alignment`.
- **Secrets**: `flux-conductr`'s SOPS setup; the same Out-of-git Inputs.
- **Tooling**: mise only; the nix flake and `src/` go.
- **`local-proxy`** stays, with no Baseline until networking 02.
- **CI** matches the siblings: fmt, lint and `make test-unit` on PRs,
  `validate.sh` and the Sync Rehearsal in test; no e2e workflow.
- No Stages: ka0s has nothing to promote.

## Order

01 first (done). 02 → 04, the Baseline check, gates everything that changes
the cluster, so each Ticket proves itself with `make test`. The Flux → Gitea →
connect chain is 05 → 06 → 10; 07, 09 and 16–19 run beside it.
