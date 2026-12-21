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
