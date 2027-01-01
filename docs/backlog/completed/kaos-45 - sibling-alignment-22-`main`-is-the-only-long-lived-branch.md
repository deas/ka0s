---
id: KAOS-45
title: 'sibling-alignment 22: `main` is the only long-lived branch'
status: done
assignee: []
created_date: '2027-01-01T12:32:17Z'
updated_date: '2027-01-01T12:32:22Z'
field_updated_at:
  content: '2027-01-01T12:32:22.629Z'
labels: []
milestone: m-7
dependencies: []
documentation:
  - docs/plans/sibling-alignment/spec.md
type: task
ordinal: 45000
workflow_history:
  - at: '2027-01-01T12:32:17Z'
    status: done
  - at: '2027-01-01T12:32:22Z'
    checked: {ac: [1, 2, 3, 4, 5, 6, 7, 8, 9]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Main checkout only from the cold rebuild on: it moves the cluster from `wip`
to `main`.

**Why:** [ADR 0004](../../adr/0004-main-only-branch.md), duplicated from
`flux-conductr`'s ADR 0004. Its
promotion-gitops 11 (FLUX-38 in flux-conductr)
did the same there, and `argocd-conductr`'s promotion-gitops 14 before it.

For the human, after that:

Out of scope: a push gate on `make gitea-push` (`argocd-conductr`'s Sync
Rehearsal; `flux-conductr` has none), and `flux-conductr`'s unit check that
the docs name only documented make targets (Backlog).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 The four Tracked Branch settings name `main`: the `FluxInstance`'s `spec.sync.ref` in `envs/local` and `envs/local-proxy`, `HUB_BRANCH` in `apps/apps/litmus-connect/job.yaml`, `appBranch` in `experiments/sock-shop/experiment.yaml`.
- [x] #2 A guard in `make test-unit` (`test/tracked_branch*.go`, ported from `flux-conductr`) checks on every branch, worktrees included, that all four name `main`. With `wip` put back in any of them it fails, naming the file and line.
- [x] #3 "Lane" becomes "worktree": `.lane` is deleted and `AGENTS.md` has a "Worktrees" section with base `main`.
- [x] #4 `docs/workflow.md` describes the loops in the siblings' shape (Static checks, Bring up, Change, Release, Tear down). `AGENTS.md`, README and Copilot's instructions point at it and name no working branch; they say what `GIT_SERVER=github` now means.
- [x] #5 `CONTEXT.md` has Tracked Branch `main`, Release and Main checkout.
- [x] #6 Links to the siblings in open Tickets read `blob/main/`. Closed Tickets stay as written.
- [x] #7 The Static checks pass.
- [x] #8 Local `main` is fast-forwarded to the work: `git diff wip main` is empty.
- [x] #9 Proven by a cold rebuild from `main` (the human's go-ahead first): `make cluster-down`, `make cluster-up`, `make test` passes; the `FluxInstance` syncs `refs/heads/main` and the ChaosHub reads `main`.
- [ ] #10 `git push origin main`; CI is green on it.
- [ ] #11 `wip` deleted locally and on `origin`.
- [ ] #12 `origin/chaos-gitops` tagged `archive/chaos-gitops`, the tag pushed, then the branch deleted: 9 commits Litmus 2.x's GitOps wrote in April 2023, on an orphan branch `main` does not hold.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:22Z

---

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

---
<!-- COMMENTS:END -->
