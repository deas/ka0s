# 06 — Gitea is the Git Server

Status: ready-for-agent
Blocked by: 05

A committed change reaches the cluster without GitHub. `GIT_SERVER` chooses
`gitea` (default), `github` or a URL at cluster creation, as in
`flux-conductr`; with Gitea, bring-up pushes the current branch's committed
state, `make gitea-push` is the edit loop and a Flux `Receiver` is the push
hook. `wip` is the Tracked Branch; a `.lane` file says Lanes are cut from and
merged into `wip`. Gitea is a Shared Component at the siblings' version.
`docs/e2e-gitea.md` is retired.

## Acceptance

- [ ] `make cluster-up` with defaults: Flux reads Gitea, `make test` passes
- [ ] A commit plus `make gitea-push` is reconciled without touching GitHub
- [ ] `GIT_SERVER=github` still works
- [ ] `.lane` exists; `docs/e2e-gitea.md` is gone; README and AGENTS.md describe the loop
