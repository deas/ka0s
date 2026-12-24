# `main` is the only long-lived branch

Status: accepted (2026-12-24); built by sibling-alignment 22. Duplicated from
`flux-conductr`'s
[ADR 0004](https://github.com/deas/flux-conductr/blob/main/docs/adr/0004-main-only-branch-per-app-stages.md),
which adopts decisions 1 and 2 of `argocd-conductr`'s ADR 0002, so the three
repos branch and release the same way.

Every file names `main` as the Tracked Branch, `main` is the only long-lived
branch, unreleased work reaches the cluster only through the in-cluster Gitea
(`make gitea-push` sends the checked-out branch as `main`), and the Release is
`git push origin main` after `make test` passed. The branch name had become
content: four settings named `wip`, while Gitea already received whatever
branch was checked out under that name, and `main` trailed `wip` by 84
commits.

The rest of the sibling's ADR (Stages, promotion tags, image automation) does
not apply: ka0s has none of them. What is ka0s's own:

- **Four settings name the Tracked Branch**, not one: each Env's
  `FluxInstance`, the ChaosHub's branch (the `litmus-connect` Job) and the
  sock-shop Experiment's `appBranch`. A unit check holds all of them at
  `main`, on every branch.
- **`wip` joins `main` by a fast-forward.** `main` was its ancestor, so no
  merge commit is needed and nothing is rewritten.

## Considered Options

- `wip` stays the Tracked Branch: ka0s would differ from both siblings with
  no reason of its own, and `main` would keep trailing.
- Files name `main` but `wip` stays the human's branch: a second long-lived
  branch again.
- A last squash of `wip` onto `main`: the commits the Tickets cite would
  vanish with the branch.

## Consequences

- `make cluster-up GIT_SERVER=github` from an unreleased checkout deploys
  GitHub's `main`, not the checkout. GitHub means released, Gitea means in
  work. That holds for all three readers: Flux, the ChaosHub (it lists the
  released Experiments) and an Experiment's target.
- One rule: `make test` passes before `git push origin main`.
- `.lane` goes. Agents work in worktrees cut from `main`; the Main checkout
  owns the cluster.
- `main`'s log is granular: every working commit, not one line per release.
