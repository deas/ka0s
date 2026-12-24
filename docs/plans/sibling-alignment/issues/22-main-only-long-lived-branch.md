# 22 — `main` is the only long-lived branch

Status: done
Blocked by: none

Main checkout only from the cold rebuild on: it moves the cluster from `wip`
to `main`.

**Why:** [ADR 0004](../../../adr/0004-main-only-branch.md), duplicated from
`flux-conductr`'s ADR 0004. Its
[promotion-gitops 11](https://github.com/deas/flux-conductr/blob/main/docs/plans/promotion-gitops/issues/11-main-only-long-lived-branch.md)
did the same there, and `argocd-conductr`'s promotion-gitops 14 before it.

## Acceptance

- [x] The four Tracked Branch settings name `main`: the `FluxInstance`'s
      `spec.sync.ref` in `envs/local` and `envs/local-proxy`, `HUB_BRANCH` in
      `apps/apps/litmus-connect/job.yaml`, `appBranch` in
      `experiments/sock-shop/experiment.yaml`.
- [x] A guard in `make test-unit` (`test/tracked_branch*.go`, ported from
      `flux-conductr`) checks on every branch, worktrees included, that all
      four name `main`. With `wip` put back in any of them it fails, naming
      the file and line.
- [x] "Lane" becomes "worktree": `.lane` is deleted and `AGENTS.md` has a
      "Worktrees" section with base `main`.
- [x] `docs/workflow.md` describes the loops in the siblings' shape (Static
      checks, Bring up, Change, Release, Tear down). `AGENTS.md`, README and
      Copilot's instructions point at it and name no working branch; they
      say what `GIT_SERVER=github` now means.
- [x] `CONTEXT.md` has Tracked Branch `main`, Release and Main checkout.
- [x] Links to the siblings in open Tickets read `blob/main/`. Closed Tickets
      stay as written.
- [x] The Static checks pass.
- [x] Local `main` is fast-forwarded to the work: `git diff wip main` is
      empty.
- [x] Proven by a cold rebuild from `main` (the human's go-ahead first):
      `make cluster-down`, `make cluster-up`, `make test` passes; the
      `FluxInstance` syncs `refs/heads/main` and the ChaosHub reads `main`.

For the human, after that:

- [ ] `git push origin main`; CI is green on it.
- [ ] `wip` deleted locally and on `origin`.
- [ ] `origin/chaos-gitops` tagged `archive/chaos-gitops`, the tag pushed,
      then the branch deleted: 9 commits Litmus 2.x's GitOps wrote in April
      2023, on an orphan branch `main` does not hold.

Out of scope: a push gate on `make gitea-push` (`argocd-conductr`'s Sync
Rehearsal; `flux-conductr` has none), and `flux-conductr`'s unit check that
the docs name only documented make targets (Backlog).

## Comments

2026-12-24 — Written from the grilling session that led to ADR 0004.

2026-12-24 — Built on `wip` (`15a46b1` and the docs commit after it). The
guard is `flux-conductr`'s, plus the value line under a `HUB_BRANCH` or
`appBranch` parameter, plus a check that each of the four files still holds
a setting (a renamed parameter would otherwise leave nothing to check).
`make fmt`, `make lint`, `make validate` and `make test-unit` pass. With
`wip` put back in each of the four settings in turn the guard failed, naming
the file and line; with `appBranch` renamed it named the file. The two open
observability Tickets' links to the siblings read `blob/main/`. Local `main`
is fast-forwarded to this commit, not pushed. Next: the cold rebuild from
`main`, on the human's go-ahead.

2026-12-24 — Cold rebuild from a `main` checkout (`0b29a5f`): `make
cluster-down`, `make cluster-up` (exit 0), `make test` passed in 527 s. The
`FluxInstance` `flux` has `spec.sync.ref: refs/heads/main`, and the
`flux-system` GitRepository stores `refs/heads/main` from Gitea. ChaosCenter's
ChaosHub `ka0s` has `repo_branch: main` (read from its MongoDB). The human's
three steps below remain.
