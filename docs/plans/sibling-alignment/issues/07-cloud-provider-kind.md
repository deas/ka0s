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
