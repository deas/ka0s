---
id: KAOS-3
title: 'chaos-hub 03: experiment_cron.yaml has drifted from experiment.yaml'
status: ready-for-agent
assignee: []
created_date: '2027-01-01T12:32:15Z'
updated_date: '2027-01-01T12:32:18Z'
field_updated_at:
  content: '2027-01-01T12:32:18.864Z'
labels: []
milestone: m-1
dependencies: []
type: task
ordinal: 3000
workflow_history:
  - at: '2027-01-01T12:32:15Z'
    status: ready-for-agent
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
`experiments/sock-shop/experiment_cron.yaml` is the CronWorkflow variant of
`experiments/sock-shop/experiment.yaml` and has fallen behind it:

- it still uses `litmus-app-deployer`
- it lacks the `appFlavour`, `httpsProxy` and `socketPath` parameters

So the cron variant does not deploy the sock-shop flavours the way the
interactive one does. Either re-derive it from `experiment.yaml` or drop it -
`experiment_cron.yaml` is optional in the hub layout.

Related: chaos-hub 04 remote-kustomize-in-workflow (DRAFT-5).

Status before the conversion: wontfix — dropped by a human, 2026-12-23
<!-- SECTION:DESCRIPTION:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:18Z

---

2026-12-23 — A human chose to drop rather than re-derive it: nobody runs the
Experiment on a schedule. `experiments/sock-shop/experiment_cron.yaml` is deleted;
the hub layout lists it as optional (docs/chaoshub.md).

---
<!-- COMMENTS:END -->
