# 13 — Locust is Core

Status: ready-for-agent
Blocked by: 08

Traffic makes Steady State, Kiali and traces measurable between probes: the
Locust load generator runs on a fresh clone, drives sock-shop through the
Gateway, and its UI has a Gateway listener. Its generated ConfigMap and make
target work again.

## Acceptance

- [ ] Fresh cluster: Locust runs and sock-shop shows request traffic without a human starting it
- [ ] `make cluster-urls` lists the Locust UI; `make test` passes
- [ ] tooling-dx 04 (if it covers the Locust target) is updated
