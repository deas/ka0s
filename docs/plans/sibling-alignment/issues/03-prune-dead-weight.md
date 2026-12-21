# 03 — Prune what never ran or is dead

Status: ready-for-agent
Blocked by: 01

What no Env references, or what never worked, is deleted (git history keeps
it): podinfo, ww-gitops, the dormant `apps/apps/flux-system`, knative-istio,
the Istio Helm-403 workarounds, `envs/production`, the stale `e2e` workflow,
the staging-to-production auto-PR workflow, and the fork helper that only
disabled `e2e`. Note: loadtest is not dead; it becomes Core in 13.

## Acceptance

- [ ] None of the listed paths exist; no doc or Makefile target points at them
- [ ] `make validate` passes
- [ ] ci-testing 02 and 03, tooling-dx 06 are `done`; tooling-dx 07 is `done` or narrowed to what is left
- [ ] AGENTS.md's dormant-components and rough-edges lists are updated
