---
id: KAOS-2
title: 'chaos-hub 01: Add this repo as a ChaosHub during setup'
status: done
assignee: []
created_date: '2027-01-01T12:32:15Z'
updated_date: '2027-01-01T12:32:18Z'
field_updated_at:
  content: '2027-01-01T12:32:18.815Z'
labels: []
milestone: m-1
dependencies: []
type: task
ordinal: 2000
workflow_history:
  - at: '2027-01-01T12:32:15Z'
    status: done
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The repo root *is* a ChaosHub (`experiments/` + `faults/`, see
[docs/chaoshub.md](../../chaoshub.md)) but nothing wires it into ChaosCenter
automatically - you still add the hub by hand in the UI after
`make connect-chaos-infra`.

Worth folding into `tools/connect-chaos-infra.sh`, which already talks to the
ChaosCenter GraphQL API and already holds an auth token at that point.
<!-- SECTION:DESCRIPTION:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:18Z

---

2026-12-22 — done by sibling-alignment 10: the connect Job registers this
repo as the `ka0s` ChaosHub from the Git Server's Tracked Branch, and
`make test` checks that it lists every Experiment.

---
<!-- COMMENTS:END -->
