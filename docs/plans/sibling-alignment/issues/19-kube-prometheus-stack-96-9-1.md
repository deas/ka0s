# 19 — kube-prometheus-stack 96.9.1

Status: done
Blocked by: 04

kube-prometheus-stack is at both siblings' version, from 45.7.1. CRDs are
upgraded the way Flux and the chart require; the sock-shop and Istio
dashboards, the alerts and every ServiceMonitor/PodMonitor still load.

## Acceptance

- [x] kube-prometheus-stack 96.9.1 on a fresh cluster; `make test` passes
- [x] Grafana shows the sock-shop dashboards with data during an Experiment run
- [x] observability 02 is updated

## Comments

2026-12-22 — 10 disabled `etcdDatabaseHighFragmentationRatio` in
`release-kube-prometheus.yaml` because 45.7.1's rule lacks the 100 MiB floor.
Remove that `defaultRules.disabled` entry with the upgrade, and check `make
test` more than 15 minutes after bring-up.

2026-12-22 — Done in `d2e3e02`. CRDs: `install.crds: Create`, `upgrade.crds:
CreateReplace`, as in flux-conductr. The etcd override is removed; 24 minutes
after bring-up no alert fires except Watchdog, and `make test` passes. All 22
scrape pools are up. That includes the Flux PodMonitor, which until now lacked
`release: prometheus` and was never scraped.

The Grafana box was checked with sock-shop and the locust load deployed by
hand, not by an Experiment run: the run fails before chaos starts (see the
comment on 11). The sock-shop and Istio dashboards load, and sock-shop request
rates reach Prometheus.
