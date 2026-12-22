# 18 — metrics-server 3.14.0

Status: done
Blocked by: 04

metrics-server is at `flux-conductr`'s version.

## Acceptance

- [x] metrics-server 3.14.0 on a fresh cluster; `make test` passes

## Comments

2026-12-22 — Done in `47a5c0d`. It was commented out before, so it now gets
deployed for the first time. As in flux-conductr, it is its own component
(`apps/infra/metrics-server`, Kustomization `infra-metrics-server`, which
depends on `infra-observability`). `kubectl top nodes` answers, and `make
install-metrics-server` is gone.
