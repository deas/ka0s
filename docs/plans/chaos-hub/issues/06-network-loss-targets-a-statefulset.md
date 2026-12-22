# pod-network-loss targets user-db as a StatefulSet, the weak flavour has a Deployment

Status: needs-triage
Blocked by: none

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
