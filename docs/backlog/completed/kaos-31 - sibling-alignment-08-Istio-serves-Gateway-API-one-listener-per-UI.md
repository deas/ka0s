---
id: KAOS-31
title: 'sibling-alignment 08: Istio serves Gateway API, one listener per UI'
status: done
assignee: []
created_date: '2027-01-01T12:32:17Z'
updated_date: '2027-01-01T12:32:21Z'
field_updated_at:
  content: '2027-01-01T12:32:21.039Z'
labels: []
milestone: m-7
dependencies:
  - KAOS-30
documentation:
  - docs/plans/sibling-alignment/spec.md
type: task
ordinal: 31000
workflow_history:
  - at: '2027-01-01T12:32:17Z'
    status: done
  - at: '2027-01-01T12:32:20Z'
    checked: {ac: [1, 2, 3]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
UIs are reached as in the siblings, one `Gateway` listener per UI with
`HTTPRoute`s, but implemented by Istio (ADR 0003): Litmus portal, Grafana,
Kiali, Gitea, sock-shop's front-end. `make cluster-urls` prints each with its
login. The `istio-ingress` chart goes. Gateway API CRDs are at the siblings'
version.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 `make cluster-urls` lists every UI; each answers through the Gateway
- [x] #2 The `istio-ingress` HelmRelease is gone; `make test` passes
- [x] #3 README's access/ports section is rewritten from the listener list
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:21Z

---

**2026-12-22 — done.** Gateway API CRDs v1.6.1, standard channel, vendored in
`apps/infra/gateway-api` (`infra-gateway-api`; Istio ships none). The `local`
Gateway (`gatewayClassName: istio`) and the infra UIs' `HTTPRoute`s are in
`apps/infra/gateway` (`infra-gateway`), as in flux-conductr; Litmus's route is in
`apps/apps/litmus`, sock-shop's in its manifest (both come and go with their
owner; `argo-chaos` may manage `httproutes`). Listeners: litmus 9091, grafana
3000, kiali 20001, hubble-ui 8080, zipkin 9411 (until 20), gitea 3030,
sock-shop 8079. Every UI Service is ClusterIP now; the only LoadBalancer is the
proxy istiod deploys (`gateway/local-istio`). `make cluster-urls`
(`tools/gateway-urls`) prints each with its login; the ChaosCenter test goes
through the Gateway.

Beyond the ticket: Istio 1.30.3 → 1.32.2 and Kiali 2.29.0 → 2.36.1. Istio 1.30
reached end of life on 2026-12-17 and is built against Gateway API v1.5.1; 1.32
is built against v1.6.1, the siblings' version. Kiali 2.34+ is what Kiali tests
with Istio 1.32. The Litmus server's LoadBalancer (9002, "for remote agents")
goes without a listener: no agent outside the cluster connects.

Verified on kind-ka0s, both as an upgrade (gitea-push onto a running cluster)
and from scratch: every listener answers through the Gateway (Litmus, Grafana,
Gitea logins and a Kiali token accepted; Hubble UI, Zipkin; sock-shop's
front-end 200 while deployed); `make test` passes.

---
<!-- COMMENTS:END -->
