---
id: DRAFT-4
title: 'chaos-hub 02: Add ka0s-specific faults under faults/ka0s/'
status: Draft
assignee: []
created_date: '2027-01-01T12:32:15Z'
labels: []
milestone: m-1
dependencies: []
type: task
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
`faults/ka0s/` is an empty placeholder category. The sock-shop experiment drives
upstream `kubernetes` faults pulled from `hub.litmuschaos.io`, so this repo
currently serves a *scenario* but no faults of its own.

A category needs, per the directory contract in
[docs/chaoshub.md](../../chaoshub.md):

```
faults/ka0s/ka0s.chartserviceversion.yaml   # spec.faults[] is summed for the count
faults/ka0s/ka0s.package.yaml
faults/ka0s/<fault>/{<fault>.chartserviceversion.yaml,fault.yaml,engine.yaml}
```

An empty category does not error - it just reports zero faults.
<!-- SECTION:DESCRIPTION:END -->
