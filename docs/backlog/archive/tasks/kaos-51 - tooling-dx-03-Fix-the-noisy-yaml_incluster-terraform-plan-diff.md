---
id: KAOS-51
title: 'tooling-dx 03: Fix the noisy yaml_incluster terraform plan diff'
status: ready-for-agent
assignee: []
created_date: '2027-01-01T12:32:18Z'
updated_date: '2027-01-01T12:32:23Z'
field_updated_at:
  content: '2027-01-01T12:32:23.115Z'
labels: []
milestone: m-9
dependencies: []
type: task
ordinal: 51000
workflow_history:
  - at: '2027-01-01T12:32:18Z'
    status: ready-for-agent
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
`tofu plan` reports perpetual changes on the flux module's `yaml_incluster`
resources, so a no-op apply never reads as a no-op. Comes from
`github.com/deas/terraform-modules//flux`, which uses
`kubectl_manifest`/`kustomization` resources whose stored state does not round-trip
cleanly.

The in-code note in `tf/main.tf` -
`# TODO: Replace kubectl with kustomize in the flux module` - is the suspected fix.

Status before the conversion: wontfix — obsolete, closed by a human 2026-12-23
<!-- SECTION:DESCRIPTION:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:23Z

---

2026-12-23 — Obsolete: ADR 0002 replaced the `deas/terraform-modules//flux` module
(and its `yaml_incluster` resources) with the Flux Operator. A read-only plan on the
live cluster shows only `terraform_data.gitea_push` replaced, which is deliberate
(`timestamp()`: every apply pushes to Gitea again). That plan then failed on
something else, filed as tooling-dx 08 tofu-plan-fails-on-flux-operator-digest (KAOS-56).

---
<!-- COMMENTS:END -->
