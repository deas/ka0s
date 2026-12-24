# The docs name only documented `make` targets

Status: done
Blocked by: none

README, AGENTS.md and `docs/workflow.md` tell people which `make` targets
to run, and nothing checked that those targets still exist. `flux-conductr`
has a unit check for this (`test/doc_targets*.go`).

From the Backlog (the main-only grilling, 2026-12-24, sibling-alignment 22).

## Acceptance

- [x] `test/doc_targets.go` and `test/doc_targets_test.go`, ported unchanged
      from `flux-conductr`: every `make` invocation in README.md, AGENTS.md,
      `.github/copilot-instructions.md` and `docs/*.md` (not `docs/plans/`)
      names a target the root or `tf/` Makefile documents with `##`.
- [x] It runs in `make test-unit`, so CI gates on it.
- [x] `docs/workflow.md` and AGENTS.md's target table say so; the Backlog
      item goes.
- [x] The Static checks pass.

## Comments

- @claude (2026-12-24): The docs had no drift, so the check passed as
  soon as it was ported. Adding `make no-such-target` and
  `make -C tf generate-docs` to `docs/workflow.md` made it fail and name
  both, which shows it reads inline code and the `tf/` Makefile.
