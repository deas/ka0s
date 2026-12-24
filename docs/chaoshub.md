# This repo as a ChaosHub

The repo root doubles as a LitmusChaos ChaosHub. ChaosCenter clones it and reads
exactly two trees; nothing else in the repo is visible to it. The connect Job registers
it as the `ka0s` hub from the Git Server's Tracked Branch
([chaos-infrastructure.md](./chaos-infrastructure.md)), and `make test` fails when the
hub lists fewer Experiments than `experiments/` holds.

The sock-shop Experiment takes its target from the same place: its steps clone the
`repoURL` parameter at `appBranch` and apply `app-manifest/<appFlavour>-sock-shop.yaml`
from that clone. The load comes from Locust, a Core app Flux runs
(`apps/apps/loadtest`); the Experiment only waits for it before the first Fault. `repoURL` names GitHub in the
checkout; on Gitea's copy `make gitea-push` rewrites it with the Flux and hub URLs, so
one commit gives the ChaosHub, the target and the cluster config. The Workflow runs
as `argo-chaos`, which `apps/apps/litmus/rbac.yaml` lets deploy and delete the target.

There is **no manifest declaring the hub** — the directory names *are* the contract
(see `chaoscenter/graphql/server/pkg/chaoshub/` upstream):

```
experiments/<name>/<name>.chartserviceversion.yaml   # required; missing => silently not listed
experiments/<name>/experiment.yaml                   # the Argo Workflow
experiments/<name>/experiment_cron.yaml              # optional CronWorkflow variant (ka0s has none)
experiments/icons/                                   # skipped by name when enumerating

faults/<category>/<category>.chartserviceversion.yaml  # spec.faults[] is summed for the fault count
faults/<category>/<category>.package.yaml
faults/<category>/<fault>/{<fault>.chartserviceversion.yaml,fault.yaml,engine.yaml}
```

Because it is name-based, a hub that gets a directory wrong does not error. It just
reports **zero faults and zero experiments**.

## The 2.x → 3.x rename was structural, not cosmetic

| 2.x | 3.x |
| --- | --- |
| `charts/` | `faults/` |
| `workflows/` | `experiments/` |
| `generic` fault category | `kubernetes` |
| `spec.experiments` in a ChartServiceVersion | `spec.faults` |
| `metadata.generateName` in hub-served manifests | fixed `metadata.name` |

## What this repo actually serves

A **scenario**, not its own faults. `faults/ka0s/` is a deliberate empty placeholder.

`experiments/sock-shop/experiment.yaml` drives upstream `kubernetes` faults, which
its `install-chaos-faults` step pulls from:

```
hub.litmuschaos.io/api/chaos/<version>?file=faults/kubernetes/experiments.yaml
```

That endpoint answers **200 with a plain-text error body** for a path that does not
exist, rather than 404ing. So a wrong version or path surfaces as a `kubectl apply`
parse error, not an HTTP failure.

## The scenario deploys sock-shop itself — Flux does not

`envs/*/apps.yaml` deliberately has no entry for `apps/apps/sock-shop`. Instead the
workflow `kubectl apply`s `app-manifest/{weak,resilient}-sock-shop.yaml` as its first
step and deletes it at the end.

Those files are **pre-rendered output** of the `apps/apps/sock-shop/flavours/*`
overlays, committed because the litmus runner image has neither `kustomize` nor
`git`. Regenerate them after changing the overlays:

```sh
make render-app-manifests
```

(The committed files were rendered with an older kustomize, so a regen produces the
same resource set in a different order — expect a large but semantically empty diff.)

The `appFlavour` workflow parameter (`weak` | `resilient` | `""`) picks which one;
`""` uses a pre-existing app. Experiments default to the containerd socket
(`/var/run/containerd/containerd.sock`).

The app ships its own ServiceMonitors and its alerts (a `PrometheusRule`), so
they exist only while a run has sock-shop deployed.

## Running the Experiment without ChaosCenter

ChaosCenter fills in two labels when it starts a run; a Workflow created with
`kubectl` needs both, or it is rejected or never starts:

- `subject` — the file's `{{workflow.parameters.appNamespace}}_sock-shop` is
  not a valid label value until ChaosCenter substitutes it.
- `workflows.argoproj.io/controller-instanceid` — the Chaos Infrastructure's
  workflow-controller only takes Workflows carrying its `instanceID`
  (`workflow-controller-configmap` in `litmus`). Without it the Workflow
  sits with no status at all.

Against the Main checkout's cluster, with the target read from Gitea:

```sh
id=$(kubectl -n litmus get cm workflow-controller-configmap -o jsonpath='{.data.instanceID}')
yq '(.spec.arguments.parameters[] | select(.name=="repoURL")).value = "http://gitea-http.gitea.svc.cluster.local:3000/gitea_admin/ka0s.git"
    | .metadata.labels.subject = "sock-shop_sock-shop"
    | .metadata.labels."workflows.argoproj.io/controller-instanceid" = "'"$id"'"' \
  experiments/sock-shop/experiment.yaml | kubectl create -f -
```

A run takes about 15 minutes. Delete the finished Workflow before the next
one: its name is fixed.

## Not hub content

`assets/litmus/` holds standalone `ChaosEngine`s and old UI-exported workflows. It is
dev scratch — ChaosCenter never reads that directory.

## Related

- [chaos-infrastructure.md](./chaos-infrastructure.md) — nothing runs until an
  execution plane is connected
- `docs/plans/chaos-hub/` — open work, including adding the hub during setup
