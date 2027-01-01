---
id: KAOS-49
title: 'sock-shop 03: Catch up the cron-scheduled sock-shop workflow'
status: ready-for-agent
assignee: []
created_date: '2027-01-01T12:32:17Z'
updated_date: '2027-01-01T12:32:23Z'
field_updated_at:
  content: '2027-01-01T12:32:23.009Z'
labels: []
milestone: m-8
dependencies: []
type: task
ordinal: 49000
workflow_history:
  - at: '2027-01-01T12:32:17Z'
    status: ready-for-agent
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The scheduled variant of the sock-shop scenario has not kept pace with the
interactive one. Overlaps with chaos-hub 03 experiment-cron-drift (KAOS-3) - resolve
that first, this is the "and then actually schedule it" half.

Status before the conversion: wontfix — the cron variant is dropped, 2026-12-23
<!-- SECTION:DESCRIPTION:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:23Z

---

2026-12-23 — chaos-hub 03 dropped `experiment_cron.yaml`, so there is nothing to
schedule. Re-derive it from `experiment.yaml` if a schedule is ever wanted.

---
<!-- COMMENTS:END -->
