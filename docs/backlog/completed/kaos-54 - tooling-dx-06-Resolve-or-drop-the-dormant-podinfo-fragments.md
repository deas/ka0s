---
id: KAOS-54
title: 'tooling-dx 06: Resolve or drop the dormant podinfo fragments'
status: done
assignee: []
created_date: '2027-01-01T12:32:18Z'
updated_date: '2027-01-01T12:32:23Z'
field_updated_at:
  content: '2027-01-01T12:32:23.277Z'
labels: []
milestone: m-9
dependencies: []
type: task
ordinal: 54000
workflow_history:
  - at: '2027-01-01T12:32:18Z'
    status: done
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
`apps/apps/podinfo/` holds two fragments that were never deployed - see the
README in that directory. Either wire podinfo up as a real component with its own
`envs/*/apps.yaml` entry, or delete the directory.

Deliberately has no `kustomization.yaml` so `tools/validate.sh` stops trying to
kubeconform a patch fragment as a standalone resource.
<!-- SECTION:DESCRIPTION:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:23Z

---

2026-12-22: `apps/apps/podinfo` (and the podinfo HelmRepository) deleted in sibling-alignment 03.

---
<!-- COMMENTS:END -->
