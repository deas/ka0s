# Bump the chart pins still on 2023 versions

Status: needs-triage
Blocked by: none

Several charts have not moved in a long time:

| Chart | Pinned at | Where |
| --- | --- | --- |
| loki | 4.8.0 | `apps/infra/observability/release-loki.yaml` |
| promtail | 6.9.3 | `apps/infra/observability/release-promtail.yaml` |
| metallb | v0.13.7 | `tf/main.tf` (`data.http.metallb_native`) |


metallb is the odd one out: it is fetched as a raw manifest by Terraform, not a
HelmRelease, so bumping it is a `tf/` change. See [[../networking/03-metallb-bump]].

## Comments

2026-12-22 — sibling-alignment 19 moved kube-prometheus-stack from 45.7.1 to
96.9.1, the siblings' version, so it is off the table above.
