---
id: KAOS-26
title: 'sibling-alignment 03: Prune what never ran or is dead'
status: done
assignee: []
created_date: '2027-01-01T12:32:16Z'
updated_date: '2027-01-01T12:32:20Z'
field_updated_at:
  content: '2027-01-01T12:32:20.522Z'
labels: []
milestone: m-7
dependencies:
  - KAOS-24
documentation:
  - docs/plans/sibling-alignment/spec.md
type: task
ordinal: 26000
workflow_history:
  - at: '2027-01-01T12:32:16Z'
    status: done
  - at: '2027-01-01T12:32:20Z'
    checked: {ac: [1, 2, 3, 4]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
What no Env references, or what never worked, is deleted (git history keeps
it): podinfo, ww-gitops, the dormant `apps/apps/flux-system`, knative-istio,
the Istio Helm-403 workarounds, `envs/production`, the stale `e2e` workflow,
the staging-to-production auto-PR workflow, and the fork helper that only
disabled `e2e`. Note: loadtest is not dead; it becomes Core in 13.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 None of the listed paths exist; no doc or Makefile target points at them
- [x] #2 `make validate` passes
- [x] #3 ci-testing 02 and 03, tooling-dx 06 are `done`; tooling-dx 07 is `done` or narrowed to what is left
- [x] #4 AGENTS.md's dormant-components and rough-edges lists are updated
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:20Z

---

2026-12-22: Done. Also deleted the podinfo HelmRepository and the duplicate
`apps/infra/istio/namespace.yaml` (tooling-dx 07, now narrowed to the resilient
`db.yaml`, which chaos-hub 05 owns). `make validate` passes.

---
<!-- COMMENTS:END -->
