# Fix the noisy yaml_incluster terraform plan diff

Status: wontfix — obsolete, closed by a human 2026-12-23
Blocked by: none

`tofu plan` reports perpetual changes on the flux module's `yaml_incluster`
resources, so a no-op apply never reads as a no-op. Comes from
`github.com/deas/terraform-modules//flux`, which uses
`kubectl_manifest`/`kustomization` resources whose stored state does not round-trip
cleanly.

The in-code note in `tf/main.tf` -
`# TODO: Replace kubectl with kustomize in the flux module` - is the suspected fix.

## Comments

2026-12-23 — Obsolete: ADR 0002 replaced the `deas/terraform-modules//flux` module
(and its `yaml_incluster` resources) with the Flux Operator. A read-only plan on the
live cluster shows only `terraform_data.gitea_push` replaced, which is deliberate
(`timestamp()`: every apply pushes to Gitea again). That plan then failed on
something else, filed as [[08-tofu-plan-fails-on-flux-operator-digest]].
