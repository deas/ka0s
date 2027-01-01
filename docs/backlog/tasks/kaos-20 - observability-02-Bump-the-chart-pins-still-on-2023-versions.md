---
id: KAOS-20
title: 'observability 02: Bump the chart pins still on 2023 versions'
status: needs-human
assignee: []
created_date: '2027-01-01T12:32:16Z'
updated_date: '2027-01-01T12:32:20Z'
field_updated_at:
  content: '2027-01-01T12:32:20.045Z'
labels: []
milestone: m-5
dependencies: []
type: task
ordinal: 20000
workflow_history:
  - at: '2027-01-01T12:32:16Z'
    status: needs-human
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Several charts have not moved in a long time:

| Chart | Pinned at | Where |
| --- | --- | --- |
| loki | 4.8.0 | `apps/infra/observability/release-loki.yaml` |
| promtail | 6.9.3 | `apps/infra/observability/release-promtail.yaml` |
| metallb | v0.13.7 | `tf/main.tf` (`data.http.metallb_native`) |

metallb is the odd one out: it is fetched as a raw manifest by Terraform, not a
HelmRelease, so bumping it is a `tf/` change. See networking 03 metallb-bump (KAOS-14).

Status before the conversion: ready-for-human — waits on argocd-conductr's observability 06 (the siblings' logs pipeline)
<!-- SECTION:DESCRIPTION:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:19Z

---

2026-12-22 — sibling-alignment 19 moved kube-prometheus-stack from 45.7.1 to
96.9.1, the siblings' version, so it is off the table above.

2026-12-23 — The metallb row is stale: cloud-provider-kind replaced MetalLB
(sibling-alignment 07, networking 03 done), and `tf/` no longer fetches it. What is
left, loki and promtail, is the siblings' logs-pipeline Tickets:
argocd-conductr observability 06 (ARGO-35 in argocd-conductr)
and flux-conductr observability 08 (FLUX-26 in flux-conductr),
both `ready-for-human`. Their shape is Alloy → Loki (chart 7.7.0, single binary,
filesystem) → Grafana, with Kubernetes events as logs, Loki and the shipper as Shared
Components at one version. flux-conductr pins the same loki 4.8.0 and promtail 6.9.3
as ka0s today. So do not bump here alone: Promtail is deprecated
for Alloy, and ka0s should take whatever the siblings decide. ka0s's pipeline works
meanwhile (Loki holds Promtail's labels, Grafana has the Loki datasource).
Suggest: `ready-for-human`, waiting on argocd-conductr observability 06.

2026-12-24 — Parked by the human: `ready-for-human`, waiting on argocd-conductr
observability 06, as suggested above.

---
<!-- COMMENTS:END -->

## Questions & answers

<!-- SECTION:QUESTIONS:BEGIN -->
### Q1

Asked 2027-01-01T12:32:20Z by @claude

> This waits for ARGO-35 in argocd-conductr (logs pipeline), which waits for your decision there; nothing to answer here until it is done. Once it is: may an agent port its Loki and shipper here, at its versions?
<!-- SECTION:QUESTIONS:END -->
