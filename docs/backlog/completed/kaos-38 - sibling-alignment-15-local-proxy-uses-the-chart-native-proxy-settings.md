---
id: KAOS-38
title: 'sibling-alignment 15: local-proxy uses the chart-native proxy settings'
status: done
assignee: []
created_date: '2027-01-01T12:32:17Z'
updated_date: '2027-01-01T12:32:21Z'
field_updated_at:
  content: '2027-01-01T12:32:21.770Z'
labels: []
milestone: m-7
dependencies:
  - KAOS-28
documentation:
  - docs/plans/sibling-alignment/spec.md
type: task
ordinal: 38000
workflow_history:
  - at: '2027-01-01T12:32:17Z'
    status: done
  - at: '2027-01-01T12:32:21Z'
    checked: {ac: [1, 2, 3]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
`local-proxy` configures litmus with the litmus chart's own `proxy:` block
instead of runtime patches, so the legacy patch targets and their patch files
go. The Env is documented as having no Baseline until networking 02 gives
`make test` a proxy to run against.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 `local-proxy` renders with litmus's `proxy:` values; `make validate` passes
- [x] #2 The `patch-litmus-*` targets and their patch files are gone
- [x] #3 AGENTS.md's proxy section reflects this; networking 02 links here
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:21Z

---

**2026-12-23 — done.** `envs/local-proxy/apps.yaml` patches the `litmus`
HelmRelease with the chart's `proxy:` block (both servers, the FluxInstance's
proxy, the auth and GraphQL services' short names in `noProxy`), and the CA
bundle through `portal.server.graphqlServer.volumes`/`volumeMounts` (the
chart's two emptyDirs repeated, since a list replaces). The legacy patch's
`KUBERNETES_SERVICE_HOST` became a `genericEnv` key. `patch-litmus-ca-certs`,
`patch-litmus-proxy-env` and `assets/sample-patch-litmus-*.yaml` are gone.

Checked by rendering only, as this Ticket says: the patched values through
`helm template` give litmus-server and litmus-auth-server the proxy variables
and litmus-server the CA mount, with its existing `genericEnv` kept.
`make validate` passes. No proxy cluster was brought up (networking 02).

---
<!-- COMMENTS:END -->
