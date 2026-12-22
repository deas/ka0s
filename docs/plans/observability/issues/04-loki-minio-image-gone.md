# Loki's bundled MinIO image is gone

Status: done
Blocked by: none

Loki 4.8.0 ran in simple-scalable mode with the chart's bundled MinIO as object
store. MinIO no longer publishes community images: on 2026-12-22
`quay.io/minio/minio:RELEASE.2022-08-13T21-54-44Z` answered `401 Unauthorized` and
Docker Hub has no such tag. `loki-minio-0` sat in `ImagePullBackOff`, the `loki`
HelmRelease never became Ready, and `infra-observability` blocked `infra-cilium`,
`litmus` and `monitoring`.

Loki now runs as a single binary on the filesystem, the shape argocd-conductr uses.
flux-conductr has Loki switched off for now, so no Shared Component setting is
broken. promtail pushes to, and Grafana reads from, the `loki` Service.

The cost: chart 4.8.0 renders its Loki-operations dashboards only in
simple-scalable mode, so those go. Logs, the Grafana datasource and alerts are
unaffected. The version catch-up (observability 02, sibling-alignment's version
tickets) should revisit this.

## Acceptance

- [x] No MinIO in the rendered chart
- [x] promtail and the Grafana datasource point at the `loki` Service
- [x] The `loki` HelmRelease is Ready on a fresh cluster and Grafana's Loki datasource returns logs (2026-12-22)
