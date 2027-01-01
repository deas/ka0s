---
id: KAOS-8
title: 'ci-testing 03: envs/production has never run'
status: done
assignee: []
created_date: '2027-01-01T12:32:15Z'
updated_date: '2027-01-01T12:32:19Z'
field_updated_at:
  content: '2027-01-01T12:32:19.105Z'
labels: []
milestone: m-2
dependencies: []
type: task
ordinal: 8000
workflow_history:
  - at: '2027-01-01T12:32:15Z'
    status: done
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
`envs/production/` is aspirational. Before the layout rename its
`infrastructure.yaml` pointed at `./infrastructure`, a directory with no root
`kustomization.yaml`, so the Kustomization could never reconcile at all; its
`apps.yaml` pointed at an empty placeholder overlay.

It now names real, env-independent component paths and its `apps.yaml` is a
commented stub - resolvable, still untested. Only `local` is exercised.

Deciding what production means here (a second kind cluster? a real one? promotion
between them, the way argocd-conductr uses Kargo and `stage/cluster-*` branches?)
is the actual open question.
<!-- SECTION:DESCRIPTION:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:19Z

---

2026-12-22: `envs/production` deleted in sibling-alignment 03: ka0s is one cluster with no stages. Git history keeps it.

---
<!-- COMMENTS:END -->
