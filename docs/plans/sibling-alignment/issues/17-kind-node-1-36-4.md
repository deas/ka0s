# 17 — kind node image v1.36.4

Status: done
Blocked by: 04

The kind node image is at `flux-conductr`'s version, which also lifts the
Kubernetes floor that held Knative at 1.21.

## Acceptance

- [x] A fresh cluster on v1.36.4; `make test` passes
- [x] AGENTS.md's version floors are updated; knative 01 notes the blocker is gone

## Comments

2026-12-22 — Done in `dfd4224`. The node runs v1.36.4, all Kustomizations are
Ready, and `make test` passed (29 of 29) 24 minutes after bring-up, on the same
fresh cluster as 18 and 19.
