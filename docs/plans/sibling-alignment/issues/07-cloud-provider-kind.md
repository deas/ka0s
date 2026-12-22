# 07 — cloud-provider-kind replaces MetalLB

Status: done
Blocked by: 04

Every LoadBalancer Service gets its own reachable IP from cloud-provider-kind
on the host, started by the bring-up as in the siblings. MetalLB, its modules,
its fetched manifest and the shared-IP annotations go; the make targets that
open UIs read each Service's own IP.

## Acceptance

- [x] No MetalLB resource or module remains
- [x] `make open-app` opens the Litmus portal on a fresh cluster; `make test` passes
- [x] networking 03 and 04 are `done` (obsolete)

## Comments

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
