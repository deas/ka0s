# 06 — Gitea is the Git Server

Status: done
Blocked by: 05

A committed change reaches the cluster without GitHub. `GIT_SERVER` chooses
`gitea` (default), `github` or a URL at cluster creation, as in
`flux-conductr`; with Gitea, bring-up pushes the current branch's committed
state, `make gitea-push` is the edit loop and a Flux `Receiver` is the push
hook. `wip` is the Tracked Branch; a `.lane` file says Lanes are cut from and
merged into `wip`. Gitea is a Shared Component at the siblings' version.
`docs/e2e-gitea.md` is retired.

## Acceptance

- [x] `make cluster-up` with defaults: Flux reads Gitea, `make test` passes
- [x] A commit plus `make gitea-push` is reconciled without touching GitHub
- [x] `GIT_SERVER=github` still works
- [x] `.lane` exists; `docs/e2e-gitea.md` is gone; README and AGENTS.md describe the loop

## Comments

2026-12-22 — done (`f4d44c0`, `1de1fbb`), on two fresh clusters:

- `make cluster-up` (Gitea): bring-up pushed `wip` to Gitea, Flux synced
  Gitea's rewritten commit, every Kustomization was Ready and `make test`
  passed. A marker commit plus `make gitea-push` fired the Receiver straight
  away and was applied without GitHub; the sync results showed as commit
  statuses in Gitea. The marker commit was dropped afterwards.
- `make cluster-up GIT_SERVER=github`: Flux read
  `https://github.com/deas/ka0s.git`, everything Ready, `make test` passed.
- Gitea 12.7.0, the siblings' version. Its `infra-gitea` Kustomization only
  `dependsOn` infra-sources, and nothing depends on it.
