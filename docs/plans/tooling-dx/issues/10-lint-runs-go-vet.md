# `make lint` runs `go vet` as well as `tflint`

Status: done
Blocked by: none

`make lint` was `tflint --recursive` only, so nothing in CI vetted the
Baseline check's Go in `test/`, which has grown. `flux-conductr`'s
`make lint` runs `go vet ./...` before `tflint`.

From the Backlog (seen while writing `docs/workflow.md`, 2026-12-24).

## Acceptance

- [x] `make lint` runs `go vet ./...`, then `tflint --recursive`, as
      `flux-conductr`'s does.
- [x] AGENTS.md's target table and `docs/workflow.md` say so; the Backlog
      item goes.
- [x] CI needs no change: the Pull Request workflow already runs
      `make lint`, and mise installs Go from `.tool-versions`.
- [x] The Static checks pass.

## Comments

- @claude (2026-12-24): `go vet ./...` was already clean on `main`, so
  this adds a gate without any fixes. It skips `tf/.terraform/` (Go ignores
  dot directories).
