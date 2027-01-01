---
id: KAOS-5
title: >-
  chaos-hub 06: pod-network-loss targets user-db as a StatefulSet, the weak
  flavour has a Deployment
status: done
assignee: []
created_date: '2027-01-01T12:32:15Z'
updated_date: '2027-01-01T12:32:18Z'
field_updated_at:
  content: '2027-01-01T12:32:18.961Z'
labels: []
milestone: m-1
dependencies: []
type: task
ordinal: 5000
workflow_history:
  - at: '2027-01-01T12:32:15Z'
    status: done
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
The sock-shop Experiment's `pod-network-loss` step selects
`appkind: 'statefulset'`, `applabel: 'name=user-db'`
(`experiments/sock-shop/experiment.yaml`). The default `appFlavour`, `weak`,
deploys `user-db` as a Deployment, so the fault finds no target and its
ChaosResult ends in `Error` (`TARGET_SELECTION_ERROR: no target pods found`),
its probes `N/A`, while the Workflow step itself still succeeds. Only the
committed (stale, chaos-hub 05) resilient manifest has StatefulSets.

Found while verifying sibling-alignment 12. Either select by `deployment`
(or by label alone) or make both flavours agree once 05 is resolved.
`experiment_cron.yaml` has the same selector.
<!-- SECTION:DESCRIPTION:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:18Z

---

2026-12-23 — Done with 05: both flavours deploy the databases as Deployments, so
`pod-network-loss` (user-db) and the disabled `disk-fill` (catalogue-db) select
`appkind: 'deployment'`, as do `assets/litmus/pod-{network-loss,disk-fill}.yaml`.
Selecting by label alone does not work: litmus-go 3.30.0 keeps only pods whose
owner kind equals `appkind` (`filterPodsByOwnerKind` in pkg/utils/common/pods.go).
The cron variant is deleted (chaos-hub 03). Not verified by a run.

2026-12-23 — Verified on the live Gitea-mode cluster, the Workflow applied by hand
as in sibling-alignment 11, once per flavour from Gitea's `wip`. Both runs
succeeded step by step, and every fault's ChaosResult is `Pass` with both probes
`Passed`. `pod-network-loss` targeted and reverted `pod/user-db-…` in each.
`weak`'s pod-delete passed this time (it failed in 12's run): the catalogue
probe polls every 12s, so whether it catches the outage is chance.

---
<!-- COMMENTS:END -->
