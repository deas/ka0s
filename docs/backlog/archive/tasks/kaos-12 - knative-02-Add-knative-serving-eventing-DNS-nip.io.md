---
id: KAOS-12
title: 'knative 02: Add knative serving/eventing DNS (nip.io?)'
status: ready-for-agent
assignee: []
created_date: '2027-01-01T12:32:15Z'
updated_date: '2027-01-01T12:32:19Z'
field_updated_at:
  content: '2027-01-01T12:32:19.470Z'
labels: []
milestone: m-3
dependencies: []
type: task
ordinal: 12000
workflow_history:
  - at: '2027-01-01T12:32:15Z'
    status: ready-for-agent
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Type: Trial

Only `KnativeEventing` is deployed (`apps/apps/knative/eventing.yaml`);
`KnativeServing` is not, and there is no DNS wiring for it.
`apps/infra/knative/serving-default-domain.yaml` exists but is unreferenced, and
`apps/infra/knative-istio/` is a dormant component.

`nip.io` is the usual trick for giving Knative real-looking hostnames on a local
cluster without touching DNS.

Status before the conversion: wontfix — Knative is removed, 2026-12-23
<!-- SECTION:DESCRIPTION:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:19Z

---

2026-12-23 — A human chose to remove Knative: nothing used it: no Broker, Trigger, Source or Knative Service, Serving never enabled, and no Experiment touched it, for 11 pods and about 850 MiB on the node.

---
<!-- COMMENTS:END -->
