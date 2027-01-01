---
id: KAOS-52
title: 'tooling-dx 04: Add mongodb/prometheus convenience make targets'
status: done
assignee: []
created_date: '2027-01-01T12:32:18Z'
updated_date: '2027-01-01T12:32:23Z'
field_updated_at:
  content: '2027-01-01T12:32:23.167Z'
labels: []
milestone: m-9
dependencies: []
type: task
ordinal: 52000
workflow_history:
  - at: '2027-01-01T12:32:18Z'
    status: done
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Getting at the litmus MongoDB (credentials, a shell) and at Prometheus (a quick
query without the UI) is currently a matter of remembering the right
`kubectl exec` / `port-forward` incantation.

The Makefile already has this kind of ergonomics elsewhere
(`show-kiali-token`, `all-loadbalancer-services`, `workload-labels`) - add the
`##@ Misc` equivalents.
<!-- SECTION:DESCRIPTION:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:23Z

---

2026-12-23 — Done, in `##@ Misc`:
- `make litmus-mongo-login` prints `root` and its password (the `litmus-mongodb` Secret).
- `make litmus-mongo-shell` opens `mongosh` as root on the replica-set URI, so it lands
  on the primary whichever pod holds it (checked: `isWritablePrimary` true).
- `make prom-query Q='<PromQL>'` asks Prometheus through the apiserver's service proxy,
  no port-forward, and prints one `labels<TAB>value` line per series.

Found on the way: ka0s sets no MongoDB root password, so the litmus chart's
4-character default is in use. Only reachable in-cluster, but worth a secrets Ticket
if the cluster is ever shared.

---
<!-- COMMENTS:END -->
