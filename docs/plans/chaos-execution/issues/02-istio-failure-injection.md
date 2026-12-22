# Leverage Istio for failure injection

Status: needs-triage
Blocked by: none

Istio is already deployed (`apps/infra/istio`) and sock-shop is meshed by
default (its Namespace has `istio-injection: enabled`, sibling-alignment 12). Istio
`VirtualService.spec.http.fault` can inject HTTP aborts and delays at the mesh
layer - a different and complementary blast radius to the pod/network faults
litmus drives.

Would need a fault or experiment that patches the VirtualService rather than
touching the workload.
