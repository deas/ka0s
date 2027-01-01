---
id: KAOS-36
title: 'sibling-alignment 13: Locust is Core'
status: done
assignee: []
created_date: '2027-01-01T12:32:17Z'
updated_date: '2027-01-01T12:32:21Z'
field_updated_at:
  content: '2027-01-01T12:32:21.559Z'
labels: []
milestone: m-7
dependencies:
  - KAOS-31
documentation:
  - docs/plans/sibling-alignment/spec.md
type: task
ordinal: 36000
workflow_history:
  - at: '2027-01-01T12:32:17Z'
    status: done
  - at: '2027-01-01T12:32:21Z'
    checked: {ac: [1, 2, 3]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Traffic makes Steady State, Kiali and traces measurable between probes: the
Locust load generator runs on a fresh clone, drives sock-shop through the
Gateway, and its UI has a Gateway listener. Its generated ConfigMap and make
target work again.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Fresh cluster: Locust runs and sock-shop shows request traffic without a human starting it
- [x] #2 `make cluster-urls` lists the Locust UI; `make test` passes
- [x] #3 tooling-dx 04 (if it covers the Locust target) is updated
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:21Z

---

**2026-12-22 — done.** Flux runs `apps/apps/loadtest` (Kustomization `loadtest`,
after `infra-gateway`): Locust 2.48.0 with `--autostart`, 5 users waiting 1–3s,
against the Gateway's sock-shop listener, so the target gets traffic as soon as
an Experiment run deploys it; between runs the requests fail and are counted, no
traceback. Its UI is the Gateway's `locust` listener (8089). The locustfile is a
`configMapGenerator` source (a change rolls Locust); that replaces the
hand-synced copy in `locust.yaml` and `make create-locust-configmap`, which went.
The Experiment no longer applies or deletes Locust: `load-test` waits for it,
`delete-loadtest` is gone.

Read "fresh cluster ... without a human starting it" as: nobody starts the load.
sock-shop itself is only there while a run has it (no Kustomization), so on a
fresh cluster I deployed it by hand: Locust drove it at about 7.7 req/s through
the Gateway, every page answering, and `qps-test`, which read 0 in ticket 11's
runs, read 100–200, so `check-benchmark` should pass. No Experiment run was made.

Found on the way: under the v1.36.4 kind node (17) the open-files limit is about
2^31, and MySQL 5.7 in `catalogue-db` is OOM-killed seconds after starting. Its
command now caps `ulimit -n` at 65536 (both flavours and `app-manifest/`).

tooling-dx 04 does not cover the Locust target, so it is unchanged. `make test`
passes on a fresh cluster.

2026-12-23 — "No traceback" held for HTTP errors only. On a refused connection
(the Gateway not up yet after a node restart) Locust's `response.ok` re-raises
the `ConnectionError`, and the task logged a traceback. The guard now checks
`status_code == 200` (0 on a connection error).

2026-12-23 — And during `weak`'s run (start-up and the catalogue pod-delete) a
200 can carry a body that is not JSON; `response.json()` raised about 100
times. `catalogue_of` returns None for both cases.

---
<!-- COMMENTS:END -->
