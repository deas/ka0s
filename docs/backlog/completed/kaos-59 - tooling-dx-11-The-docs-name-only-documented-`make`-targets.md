---
id: KAOS-59
title: 'tooling-dx 11: The docs name only documented `make` targets'
status: done
assignee: []
created_date: '2027-01-01T12:32:18Z'
updated_date: '2027-01-01T12:32:23Z'
field_updated_at:
  content: '2027-01-01T12:32:23.706Z'
labels: []
milestone: m-9
dependencies: []
type: task
ordinal: 59000
workflow_history:
  - at: '2027-01-01T12:32:18Z'
    status: done
  - at: '2027-01-01T12:32:23Z'
    checked: {ac: [1, 2, 3, 4]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
README, AGENTS.md and `docs/workflow.md` tell people which `make` targets
to run, and nothing checked that those targets still exist. `flux-conductr`
has a unit check for this (`test/doc_targets*.go`).

From the Backlog (the main-only grilling, 2026-12-24, sibling-alignment 22).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 `test/doc_targets.go` and `test/doc_targets_test.go`, ported unchanged from `flux-conductr`: every `make` invocation in README.md, AGENTS.md, `.github/copilot-instructions.md` and `docs/*.md` (not `docs/plans/`) names a target the root or `tf/` Makefile documents with `##`.
- [x] #2 It runs in `make test-unit`, so CI gates on it.
- [x] #3 `docs/workflow.md` and AGENTS.md's target table say so; the Backlog item goes.
- [x] #4 The Static checks pass.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:23Z

---

- @claude (2026-12-24): The docs had no drift, so the check passed as
  soon as it was ported. Adding `make no-such-target` and
  `make -C tf generate-docs` to `docs/workflow.md` made it fail and name
  both, which shows it reads inline code and the `tf/` Makefile.

---
<!-- COMMENTS:END -->
