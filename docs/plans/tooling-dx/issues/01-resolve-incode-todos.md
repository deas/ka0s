# Resolve the in-code TODO tags

Status: needs-triage
Blocked by: none

Resolve the in-code `TODO` tags - they carry context that is not written down
anywhere else. `grep -rn TODO --include='*.tf' --include='*.yaml' --include='*.sh' .`

The loudest one is `# TODO: Whoa! The ultimate mess. Can we do better?` in
`tf/main.tf`, over the block that parses the cilium chart version and values out
of `apps/infra/cilium/release-cilium.yaml` so the Flux HelmRelease stays the
single source of truth.
