# 23 — The siblings' guiding principles and agent hand-back

Status: done
Blocked by: none

`argocd-conductr` (`bfd5fa4`) and `flux-conductr` (`cd8fb46`) gained guiding
principles, the rule that an agent hands back a pushed `feature-*` branch, and
the note that clusters need rootful Docker.

## Acceptance

- [x] AGENTS.md, README.md, `docs/workflow.md` and Copilot's instructions say so.

## Comments

2026-12-29 — Compared up to `argocd-conductr` `bfd5fa4` and `flux-conductr`
`504707f`. The Shared Component and tool pins already match. Tempo (20) and
the logs pipeline (observability 01, 02) still wait: `argocd-conductr`'s
observability 04 and 06 are open. The Sync Rehearsal is ci-testing 04, the
`make test` fix ci-testing 05, recordings a Backlog question.
