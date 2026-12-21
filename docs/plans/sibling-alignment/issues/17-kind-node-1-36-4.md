# 17 — kind node image v1.36.4

Status: ready-for-agent
Blocked by: 04

The kind node image is at `flux-conductr`'s version, which also lifts the
Kubernetes floor that held Knative at 1.21.

## Acceptance

- [ ] A fresh cluster on v1.36.4; `make test` passes
- [ ] AGENTS.md's version floors are updated; knative 01 notes the blocker is gone
