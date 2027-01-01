---
id: DRAFT-1
title: 'chaos-execution 02: Leverage Istio for failure injection'
status: Draft
assignee: []
created_date: '2027-01-01T12:32:15Z'
labels: []
milestone: m-0
dependencies: []
type: task
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Istio is already deployed (`apps/infra/istio`) and sock-shop is meshed by
default (its Namespace has `istio-injection: enabled`, sibling-alignment 12). Istio
`VirtualService.spec.http.fault` can inject HTTP aborts and delays at the mesh
layer - a different and complementary blast radius to the pod/network faults
litmus drives.

Would need a fault or experiment that patches the VirtualService rather than
touching the workload.
<!-- SECTION:DESCRIPTION:END -->
