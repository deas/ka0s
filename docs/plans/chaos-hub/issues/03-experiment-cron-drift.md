# experiment_cron.yaml has drifted from experiment.yaml

Status: wontfix — dropped by a human, 2026-12-23
Blocked by: none

`experiments/sock-shop/experiment_cron.yaml` is the CronWorkflow variant of
`experiments/sock-shop/experiment.yaml` and has fallen behind it:

- it still uses `litmus-app-deployer`
- it lacks the `appFlavour`, `httpsProxy` and `socketPath` parameters

So the cron variant does not deploy the sock-shop flavours the way the
interactive one does. Either re-derive it from `experiment.yaml` or drop it -
`experiment_cron.yaml` is optional in the hub layout.

Related: [[04-remote-kustomize-in-workflow]].

## Comments

2026-12-23 — A human chose to drop rather than re-derive it: nobody runs the
Experiment on a schedule. `experiments/sock-shop/experiment_cron.yaml` is deleted;
the hub layout lists it as optional (docs/chaoshub.md).
