# release-jaeger.yaml is pinned at 0.69.1 and unreferenced

Status: needs-triage
Blocked by: none

`apps/infra/istio/base/release-jaeger.yaml` is not listed in any
`kustomization.yaml`, so it is dead weight that `tools/validate.sh` nonetheless
parses. Tracing currently goes through zipkin
(`apps/infra/istio/base/zipkin.yaml`).

Either wire it up on a current chart version or delete it.
