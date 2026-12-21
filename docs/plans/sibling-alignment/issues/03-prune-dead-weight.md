# 03 — Prune what never ran or is dead

Status: done
Blocked by: 01

What no Env references, or what never worked, is deleted (git history keeps
it): podinfo, ww-gitops, the dormant `apps/apps/flux-system`, knative-istio,
the Istio Helm-403 workarounds, `envs/production`, the stale `e2e` workflow,
the staging-to-production auto-PR workflow, and the fork helper that only
disabled `e2e`. Note: loadtest is not dead; it becomes Core in 13.

## Acceptance

- [x] None of the listed paths exist; no doc or Makefile target points at them
- [x] `make validate` passes
- [x] ci-testing 02 and 03, tooling-dx 06 are `done`; tooling-dx 07 is `done` or narrowed to what is left
- [x] AGENTS.md's dormant-components and rough-edges lists are updated

## Comments

2026-12-22: Done. Also deleted the podinfo HelmRepository and the duplicate
`apps/infra/istio/namespace.yaml` (tooling-dx 07, now narrowed to the resilient
`db.yaml`, which chaos-hub 05 owns). `make validate` passes.
