---
id: KAOS-50
title: 'tooling-dx 01: Resolve the in-code TODO tags'
status: done
assignee: []
created_date: '2027-01-01T12:32:18Z'
updated_date: '2027-01-01T12:32:23Z'
field_updated_at:
  content: '2027-01-01T12:32:23.062Z'
labels: []
milestone: m-9
dependencies: []
type: task
ordinal: 50000
workflow_history:
  - at: '2027-01-01T12:32:18Z'
    status: done
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Resolve the in-code `TODO` tags - they carry context that is not written down
anywhere else. `grep -rn TODO --include='*.tf' --include='*.yaml' --include='*.sh' .`

The loudest one is `# TODO: Whoa! The ultimate mess. Can we do better?` in
`tf/main.tf`, over the block that parses the cilium chart version and values out
of `apps/infra/cilium/release-cilium.yaml` so the Flux HelmRelease stays the
single source of truth.
<!-- SECTION:DESCRIPTION:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:23Z

---

2026-12-23 — Done. Removed as stale: the `argo-chaos` ServiceMonitor "forbidden"
note (sibling-alignment 11 fixed the RBAC; today's runs deploy them) and the unused
`app-manifest/monitors.yaml` it sat in (both flavours carry the same 7
ServiceMonitors); the chaos-exporter "matches nothing" note (Prometheus scrapes it,
`litmuschaos_*` series present); cilium's "could go to controllers" (that split is
gone). The vestigial substitute variables (`gitops_branch`, `env`, `aws_acc_id`)
are gone from both envs; only `infra-cilium` keeps `postBuild` for `cluster_name`.
Reworded as notes: the two in `tf/main.tf` (cilium values from the HelmRelease;
the control-plane wait, needed as `wait_for_ready` is off). Pointed at their
Tickets: the eventrouter replacement (observability 01), the workflow's
kustomize/git ones (chaos-hub 04). Locust's checkout stays off, its "~10% errors"
marked unverified. Left: one TODO in vendored upstream code
(`apps/infra/gateway-api/standard-install.yaml`).

---
<!-- COMMENTS:END -->
