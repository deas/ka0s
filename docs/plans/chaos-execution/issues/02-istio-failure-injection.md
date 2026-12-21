# Leverage Istio for failure injection

Status: needs-triage
Blocked by: none

Istio is already deployed (`apps/infra/istio` + `apps/infra/istio-ingress`) and
sock-shop can be meshed with `make apply-mesh-sock-shop`. Istio
`VirtualService.spec.http.fault` can inject HTTP aborts and delays at the mesh
layer - a different and complementary blast radius to the pod/network faults
litmus drives.

Would need a fault or experiment that patches the VirtualService rather than
touching the workload.
