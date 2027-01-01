---
id: KAOS-63
title: 'chaos-hub 07: pod-delete''s probe can miss an outage'
status: needs-human
assignee: []
created_date: '2027-01-01T12:32:27Z'
updated_date: '2027-01-01T12:32:27Z'
field_updated_at:
  content: '2027-01-01T12:32:27.256Z'
labels: []
milestone: m-1
dependencies: []
type: task
ordinal: 44000
workflow_history:
  - at: '2027-01-01T12:32:27Z'
    status: needs-human
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
From the backlog file, 2026-12-29: `pod-delete` passes on `weak` although every shopper request failed for about 20 s (`assets/experiment.cast`, 03:49 to 04:11). Its probe asks `/catalogue` every 12 s with 3 retries, so it can miss the outage.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 The decision is recorded: the probe is stricter, or `docs/` says that such an outage is within the Steady State
<!-- AC:END -->

## Questions & answers

<!-- SECTION:QUESTIONS:BEGIN -->
### Q1

Asked 2027-01-01T12:32:27Z by @claude

> `pod-delete` passes on `weak` although shoppers got errors for about 20 s. Should the probe be stricter, so that such a run fails, or is that outage within the Steady State? An agent then changes the probe or writes the limit down.
<!-- SECTION:QUESTIONS:END -->
