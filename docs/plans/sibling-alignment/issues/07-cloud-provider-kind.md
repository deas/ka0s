# 07 — cloud-provider-kind replaces MetalLB

Status: ready-for-agent
Blocked by: 04

Every LoadBalancer Service gets its own reachable IP from cloud-provider-kind
on the host, started by the bring-up as in the siblings. MetalLB, its modules,
its fetched manifest and the shared-IP annotations go; the make targets that
open UIs read each Service's own IP.

## Acceptance

- [ ] No MetalLB resource or module remains
- [ ] `make open-app` opens the Litmus portal on a fresh cluster; `make test` passes
- [ ] networking 03 and 04 are `done` (obsolete)

## Comments

2026-12-22: Done in `aa8a9d0`, except the live checks. A fresh `make cluster-up`
gets past the old MetalLB failure and starts or reuses cloud-provider-kind. No
LoadBalancer Service existed yet to get an IP: Flux syncs GitHub's `wip`, which
did not have this commit, and was stuck on Istio's move off Google Cloud
(networking 07). `make open-app` and `make test` wait for a push.
