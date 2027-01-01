---
id: KAOS-58
title: 'tooling-dx 10: `make lint` runs `go vet` as well as `tflint`'
status: done
assignee: []
created_date: '2027-01-01T12:32:18Z'
updated_date: '2027-01-01T12:32:23Z'
field_updated_at:
  content: '2027-01-01T12:32:23.603Z'
labels: []
milestone: m-9
dependencies: []
type: task
ordinal: 58000
workflow_history:
  - at: '2027-01-01T12:32:18Z'
    status: done
  - at: '2027-01-01T12:32:23Z'
    checked: {ac: [1, 2, 3, 4]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
`make lint` was `tflint --recursive` only, so nothing in CI vetted the
Baseline check's Go in `test/`, which has grown. `flux-conductr`'s
`make lint` runs `go vet ./...` before `tflint`.

From the Backlog (seen while writing `docs/workflow.md`, 2026-12-24).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 `make lint` runs `go vet ./...`, then `tflint --recursive`, as `flux-conductr`'s does.
- [x] #2 AGENTS.md's target table and `docs/workflow.md` say so; the Backlog item goes.
- [x] #3 CI needs no change: the Pull Request workflow already runs `make lint`, and mise installs Go from `.tool-versions`.
- [x] #4 The Static checks pass.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:23Z

---

- @claude (2026-12-24): `go vet ./...` was already clean on `main`, so
  this adds a gate without any fixes. It skips `tf/.terraform/` (Go ignores
  dot directories).

---
<!-- COMMENTS:END -->
