---
id: KAOS-13
title: 'networking 01: Use NodePort instead of LoadBalancer locally'
status: done
assignee: []
created_date: '2027-01-01T12:32:16Z'
updated_date: '2027-01-01T12:32:19Z'
field_updated_at:
  content: '2027-01-01T12:32:19.521Z'
labels: []
milestone: m-4
dependencies: []
type: task
ordinal: 13000
workflow_history:
  - at: '2027-01-01T12:32:16Z'
    status: done
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The `local` env uses metallb and shares a single IP across services with
`metallb.universe.tf/allow-shared-ip` (Litmus portal 9091, litmus server 9002,
Grafana 3000, Zipkin 9411, Kiali 20001).

The ancestor `flux-conductr` used NodePort instead, which drops the metallb
dependency entirely and works with kind's `extra_port_mappings` - the commented-out
block in `tf/variables.tf` is the remnant of that approach.

Tradeoff: metallb gives stable service IPs that `tools/connect-chaos-infra.sh`
depends on (the ChaosCenter endpoint has to be reachable from *both* the host and
inside the cluster, so a port-forward will not do). Any move to NodePort has to
keep that property.
<!-- SECTION:DESCRIPTION:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:19Z

---

2026-12-22: Decided otherwise: cloud-provider-kind gives each LoadBalancer Service its own IP (sibling-alignment 07), as in both siblings.

---
<!-- COMMENTS:END -->
