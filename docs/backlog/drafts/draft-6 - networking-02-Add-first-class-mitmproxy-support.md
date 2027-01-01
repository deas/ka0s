---
id: DRAFT-6
title: 'networking 02: Add first-class mitmproxy support'
status: Draft
assignee: []
created_date: '2027-01-01T12:32:16Z'
labels: []
milestone: m-4
dependencies: []
type: task
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The proxy/custom-CA path is a deliberate design point (`envs/local-proxy`,
`make create-ca-res`, the `ca-certs` ConfigMap overlay) but `mitmproxy` itself is
run out of band on the host.

Shipping a deployment would make the proxy scenario reproducible instead of
"works on my machine". Note the chicken-and-egg comment in
`envs/local-proxy/flux-system/kustomization.yaml`: the proxy cannot be patched at
bootstrap when the initial repo fetch is already over HTTPS.

### Comments before the conversion

2026-12-23 — sibling-alignment 15 moved litmus to the chart's own proxy
settings (sibling-alignment 15 local-proxy-native (KAOS-38), `envs/local-proxy/apps.yaml`). `local-proxy`
has no Baseline until this Ticket gives `make test` a proxy to run against.
<!-- SECTION:DESCRIPTION:END -->
