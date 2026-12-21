# Bump the chart pins still on 2023 versions

Status: needs-triage
Blocked by: none

Several charts have not moved in a long time:

| Chart | Pinned at | Where |
| --- | --- | --- |
| kube-prometheus-stack | 45.7.1 | `apps/infra/observability/release-kube-prometheus.yaml` |
| loki | 4.8.0 | `apps/infra/observability/release-loki.yaml` |
| promtail | 6.9.3 | `apps/infra/observability/release-promtail.yaml` |
| metallb | v0.13.7 | `tf/main.tf` (`data.http.metallb_native`) |

For comparison, argocd-conductr runs kube-prometheus-stack 65.1.0.

metallb is the odd one out: it is fetched as a raw manifest by Terraform, not a
HelmRelease, so bumping it is a `tf/` change. See [[../networking/03-metallb-bump]].
