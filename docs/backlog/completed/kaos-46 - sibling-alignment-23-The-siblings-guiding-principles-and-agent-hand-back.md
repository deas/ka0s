---
id: KAOS-46
title: 'sibling-alignment 23: The siblings'' guiding principles and agent hand-back'
status: done
assignee: []
created_date: '2027-01-01T12:32:17Z'
updated_date: '2027-01-01T12:32:22Z'
field_updated_at:
  content: '2027-01-01T12:32:22.739Z'
labels: []
milestone: m-7
dependencies: []
documentation:
  - docs/plans/sibling-alignment/spec.md
type: task
ordinal: 46000
workflow_history:
  - at: '2027-01-01T12:32:17Z'
    status: done
  - at: '2027-01-01T12:32:22Z'
    checked: {ac: [1]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
`argocd-conductr` (`bfd5fa4`) and `flux-conductr` (`cd8fb46`) gained guiding
principles, the rule that an agent hands back a pushed `feature-*` branch, and
the note that clusters need rootful Docker.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 AGENTS.md, README.md, `docs/workflow.md` and Copilot's instructions say so.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:22Z

---

2026-12-29 — Compared up to `argocd-conductr` `bfd5fa4` and `flux-conductr`
`504707f`. The Shared Component and tool pins already match. Tempo (20) and
the logs pipeline (observability 01, 02) still wait: `argocd-conductr`'s
observability 04 and 06 are open. The Sync Rehearsal is ci-testing 04, the
`make test` fix ci-testing 05, recordings a Backlog question.

---
<!-- COMMENTS:END -->
