---
id: KAOS-60
title: >-
  tooling-dx 12: `make generate-docs` regenerates `tf/README.md` with
  terraform-docs
status: done
assignee: []
created_date: '2027-01-01T12:32:18Z'
updated_date: '2027-01-01T12:32:23Z'
field_updated_at:
  content: '2027-01-01T12:32:23.814Z'
labels: []
milestone: m-9
dependencies: []
type: task
ordinal: 60000
workflow_history:
  - at: '2027-01-01T12:32:18Z'
    status: done
  - at: '2027-01-01T12:32:23Z'
    checked: {ac: [1, 2, 3, 4]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
`tf/README.md` has an inputs/outputs table between terraform-docs markers,
but the only way to regenerate it was `make -C tf docker-generate-docs`,
which needs Google's old `cft/developer-tools` image. `flux-conductr` runs
terraform-docs from `.tool-versions`, with `tf/.terraform-docs.yml`.

From the Backlog (seen while writing `docs/workflow.md`, 2026-12-24).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 `terraform-docs` is pinned in `.tool-versions` at `flux-conductr`'s version (0.25.1), and `tf/.terraform-docs.yml` is `flux-conductr`'s.
- [x] #2 `make generate-docs` regenerates the tables in `tf/README.md`; `docker-generate-docs` goes.
- [x] #3 AGENTS.md (target table, generated files, what a worktree runs), `docs/workflow.md` and `tf/README.md` say so; the Backlog item goes.
- [x] #4 The Static checks pass.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:23Z

---

- @claude (2026-12-24): The target is in the root Makefile, not in
  `tf/Makefile` as in `flux-conductr`, because AGENTS.md says a worktree
  never runs anything under `make -C tf`. terraform-docs only reads
  `tf/*.tf` and writes `tf/README.md`, so it is a generator a worktree can
  run, like `make render-app-manifests`. The table was already current:
  regenerating only changed the table's separator rows.

---
<!-- COMMENTS:END -->
