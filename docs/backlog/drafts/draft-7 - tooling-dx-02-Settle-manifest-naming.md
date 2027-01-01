---
id: DRAFT-7
title: 'tooling-dx 02: Settle manifest naming'
status: Draft
assignee: []
created_date: '2027-01-01T12:32:18Z'
labels: []
milestone: m-9
dependencies: []
type: task
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Naming inside component directories is inconsistent: `release.yaml` vs
`release-<name>.yaml` vs `manifest-<name>.yaml` vs bare `<name>.yaml`, and
`namespace.yaml` appears at several levels.

The `envs/` + `apps/infra` + `apps/apps` rename settled the *directory* names
against argocd-conductr; the file names inside them are still ad hoc.
<!-- SECTION:DESCRIPTION:END -->
