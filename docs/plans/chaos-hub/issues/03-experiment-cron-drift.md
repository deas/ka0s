# experiment_cron.yaml has drifted from experiment.yaml

Status: needs-triage
Blocked by: none

`experiments/sock-shop/experiment_cron.yaml` is the CronWorkflow variant of
`experiments/sock-shop/experiment.yaml` and has fallen behind it:

- it still uses `litmus-app-deployer`
- it lacks the `appFlavour`, `httpsProxy` and `socketPath` parameters

So the cron variant does not deploy the sock-shop flavours the way the
interactive one does. Either re-derive it from `experiment.yaml` or drop it -
`experiment_cron.yaml` is optional in the hub layout.

Related: [[04-remote-kustomize-in-workflow]].
