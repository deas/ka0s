# Litmus scratch manifests

These are **not** ChaosHub content — ChaosCenter never reads this directory. They
moved here when the hub was ported from the Litmus 2.x layout (`workflows/` +
`charts/`) to the 3.x layout (`experiments/` + `faults/`), because the 3.x hub
only serves `experiments/<name>/{<name>.chartserviceversion.yaml,experiment.yaml}`
and anything else in that tree is dead weight.

| File | What it is |
|---|---|
| `pod-*.yaml` | Standalone `ChaosEngine`s, one per fault, extracted from the sock-shop experiment. `kubectl apply` one to run a single fault without driving the whole Argo workflow. |
| `workflow-template-*.yaml` | Argo `Workflow`s exported from the 2.x Litmus UI. They carry a hardcoded `workflows.argoproj.io/controller-instanceid` from a long-gone cluster, so they will not run as-is. |

Both sets are still on 2.x conventions and reference the `argo-chaos` /
`litmus-admin` service accounts, which only exist once a Chaos Infrastructure is
connected (3.x dropped the self-agent). See the README for that.
