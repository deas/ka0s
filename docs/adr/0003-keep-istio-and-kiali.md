# ka0s keeps Istio and Kiali, which its siblings deleted

Status: accepted (2026-12-21). Istio as the Gateway API implementation is in
(sibling-alignment 08); the meshed target by default is not yet (12).

`flux-conductr` deleted Istio, Kiali and Zipkin as superseded by Cilium, Hubble
and the Envoy Gateway, and `argocd-conductr` never ran them. Both siblings only
need to see traffic entering through the Gateway. ka0s needs to see traffic
*between* the target's services while Faults hit it, and Hubble without L7
visibility does not show that. Cilium's L7 visibility broke traffic on kind in
`flux-conductr` (its observability 05). So Istio (`istiod`) and Kiali stay Core
Components here, and the sock-shop Experiment deploys its target meshed by
default, so Kiali shows the target under fault on every run instead of only
after a manual `make apply-mesh-sock-shop`.

This is a deviation the siblings' ADR 0001 allows: "close" means shared
vocabulary, a Baseline of the same shape and Shared Components pinned to the
same versions, not the same component set.

## Considered Options

- **Delete the mesh like `flux-conductr`** and wait for tracing (a successor
  app with built-in OpenTelemetry, or the siblings' shared Tempo/OTel Ticket)
  to restore east-west visibility: rejected, ka0s would lose a working view of
  the chaos target until then.
- **Keep the mesh as a Trial**, off on a fresh clone: rejected, the view
  matters on every Experiment run, not only while a Ticket explores it.

## Consequences

- Cilium runs with `kubeProxyReplacement: true`, so it needs
  `socketLB.hostNamespaceOnly: true`, or its socket load-balancing bypasses the
  sidecars' traffic redirection.
- Istio's version is ka0s's own, not a Shared Component.
- Istio is also the Gateway API implementation (`gatewayClassName: istio`):
  the same `Gateway`, listener-per-UI and `HTTPRoute` shape as the siblings,
  without the Envoy Gateway they run, so one proxy stack, and edge traffic to
  the meshed target is in-mesh and visible in Kiali. The `istio-ingress`
  chart goes. `flux-conductr`'s Envoy Gateway PodMonitor and routes dashboard
  do not carry over.
- LoadBalancer IPs come from cloud-provider-kind, as in the siblings; MetalLB
  goes.
