# 19 — kube-prometheus-stack 96.9.1

Status: ready-for-agent
Blocked by: 04

kube-prometheus-stack is at both siblings' version, from 45.7.1. CRDs are
upgraded the way Flux and the chart require; the sock-shop and Istio
dashboards, the alerts and every ServiceMonitor/PodMonitor still load.

## Acceptance

- [ ] kube-prometheus-stack 96.9.1 on a fresh cluster; `make test` passes
- [ ] Grafana shows the sock-shop dashboards with data during an Experiment run
- [ ] observability 02 is updated

## Comments

2026-12-22 — 10 disabled `etcdDatabaseHighFragmentationRatio` in
`release-kube-prometheus.yaml` because 45.7.1's rule lacks the 100 MiB floor.
Remove that `defaultRules.disabled` entry with the upgrade, and check `make
test` more than 15 minutes after bring-up.
