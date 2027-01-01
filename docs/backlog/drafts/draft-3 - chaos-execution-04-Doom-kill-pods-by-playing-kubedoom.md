---
id: DRAFT-3
title: 'chaos-execution 04: Doom: kill pods by playing kubedoom'
status: Draft
assignee: []
created_date: '2027-01-01T12:32:15Z'
labels: []
milestone: m-0
dependencies: []
type: task
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Type: Trial

`apps/apps/doom` runs kubedoom (deas's `doom` chart 0.1.2,
`storaxdev/kubedoom:0.5.0`): every pod is a monster, and shooting one deletes
it, a hands-on fault. It comes up with every cold rebuild and nothing Core
depends on it (sibling-alignment 14). Reach it with a VNC client:
`kubectl -n doom port-forward svc/doom 5900`, password `idbehold`.

Open questions for whoever claims it: the chart binds `cluster-admin` and
kubedoom targets every namespace, so a stray shot can hit the platform; the
chart (2023) has no `NAMESPACE` value to point it at sock-shop, and the image
is amd64 only. It may graduate, be scoped to the target, or go.
<!-- SECTION:DESCRIPTION:END -->
