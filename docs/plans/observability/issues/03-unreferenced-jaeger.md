# release-jaeger.yaml is pinned at 0.69.1 and unreferenced

Status: done
Blocked by: none

`apps/infra/istio/base/release-jaeger.yaml` is not listed in any
`kustomization.yaml`, so it is dead weight that `tools/validate.sh` nonetheless
parses. Tracing currently goes through zipkin
(`apps/infra/istio/base/zipkin.yaml`).

Either wire it up on a current chart version or delete it.

## Comments

2026-12-23 — Done: deleted, not wired up. sibling-alignment 20 replaces Zipkin
and Jaeger with Tempo, so a current Jaeger would only be removed again.
`apps/infra/sources/jaegertracing.yaml`, its HelmRepository, was commented out
of the sources and goes too; no Jaeger resource is on the cluster.
`kustomize build apps/infra/istio` and `apps/infra/sources` are unchanged in content.
