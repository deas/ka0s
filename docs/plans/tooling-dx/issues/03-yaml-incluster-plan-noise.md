# Fix the noisy yaml_incluster terraform plan diff

Status: needs-triage
Blocked by: none

`tofu plan` reports perpetual changes on the flux module's `yaml_incluster`
resources, so a no-op apply never reads as a no-op. Comes from
`github.com/deas/terraform-modules//flux`, which uses
`kubectl_manifest`/`kustomization` resources whose stored state does not round-trip
cleanly.

The in-code note in `tf/main.tf` -
`# TODO: Replace kubectl with kustomize in the flux module` - is the suspected fix.
