---
id: KAOS-24
title: 'sibling-alignment 01: Move the tracker to docs/plans/'
status: done
assignee: []
created_date: '2027-01-01T12:32:16Z'
updated_date: '2027-01-01T12:32:20Z'
field_updated_at:
  content: '2027-01-01T12:32:20.310Z'
labels: []
milestone: m-7
dependencies: []
documentation:
  - docs/plans/sibling-alignment/spec.md
type: task
ordinal: 24000
workflow_history:
  - at: '2027-01-01T12:32:16Z'
    status: done
  - at: '2027-01-01T12:32:20Z'
    checked: {ac: [1, 2, 3, 4]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Tickets move from `.scratch/` to `docs/plans/<theme>/`, with the siblings'
tracker and triage docs, a `Blocked by:` line on every Ticket and a
`docs/TODO.md` Backlog. AGENTS.md records what "aligned" means and the
version policy.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 `.scratch/` is gone; every Ticket is under `docs/plans/` with `Status:` and `Blocked by:`
- [x] #2 `docs/agents/issue-tracker.md` and `triage-labels.md` match `flux-conductr`'s
- [x] #3 `docs/TODO.md` exists; no reference to `.scratch/` remains
- [x] #4 AGENTS.md states the alignment definition and the version policy
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:20Z

---

2026-12-21: Done in `5452444`.

---
<!-- COMMENTS:END -->
