# 08 — Istio serves Gateway API, one listener per UI

Status: ready-for-agent
Blocked by: 07

UIs are reached as in the siblings, one `Gateway` listener per UI with
`HTTPRoute`s, but implemented by Istio (ADR 0003): Litmus portal, Grafana,
Kiali, Gitea, sock-shop's front-end. `make cluster-urls` prints each with its
login. The `istio-ingress` chart goes. Gateway API CRDs are at the siblings'
version.

## Acceptance

- [ ] `make cluster-urls` lists every UI; each answers through the Gateway
- [ ] The `istio-ingress` HelmRelease is gone; `make test` passes
- [ ] README's access/ports section is rewritten from the listener list
