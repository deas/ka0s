---
id: KAOS-30
title: 'sibling-alignment 07: cloud-provider-kind replaces MetalLB'
status: done
assignee: []
created_date: '2027-01-01T12:32:17Z'
updated_date: '2027-01-01T12:32:20Z'
field_updated_at:
  content: '2027-01-01T12:32:20.937Z'
labels: []
milestone: m-7
dependencies:
  - KAOS-27
documentation:
  - docs/plans/sibling-alignment/spec.md
type: task
ordinal: 30000
workflow_history:
  - at: '2027-01-01T12:32:17Z'
    status: done
  - at: '2027-01-01T12:32:20Z'
    checked: {ac: [1, 2, 3]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Every LoadBalancer Service gets its own reachable IP from cloud-provider-kind
on the host, started by the bring-up as in the siblings. MetalLB, its modules,
its fetched manifest and the shared-IP annotations go; the make targets that
open UIs read each Service's own IP.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 No MetalLB resource or module remains
- [x] #2 `make open-app` opens the Litmus portal on a fresh cluster; `make test` passes
- [x] #3 networking 03 and 04 are `done` (obsolete)
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:20Z

---

2026-12-22: Done in `aa8a9d0`, except the live checks. A fresh `make cluster-up`
gets past the old MetalLB failure and starts or reuses cloud-provider-kind. No
LoadBalancer Service existed yet to get an IP: Flux syncs GitHub's `wip`, which
did not have this commit, and was stuck on Istio's move off Google Cloud
(networking 07). `make open-app` and `make test` wait for a push.

2026-12-22: Verified after the push. Every LoadBalancer Service gets its own IP
from cloud-provider-kind (Litmus frontend and server, Kiali, tracing,
istio-ingress) and each answers from the host; `make open-app` prints the
frontend's URL, and `make test` passes. One fix was needed: with kube-proxy
replacement, cilium has to serve kube-proxy's healthz port
(`kubeProxyReplacementHealthzBindAddr: 0.0.0.0:10256`, as flux-conductr does),
because cloud-provider-kind's proxies health-check it; without it every
LoadBalancer IP timed out.

---
<!-- COMMENTS:END -->
