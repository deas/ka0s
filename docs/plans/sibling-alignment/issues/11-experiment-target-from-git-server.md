# 11 — The Experiment's target comes from the Git Server

Status: done
Blocked by: 10

The sock-shop Experiment deploys its target's manifests from the Git Server
and Tracked Branch instead of a hardcoded GitHub clone, so ChaosHub, target and
Flux config come from the same commit.

## Acceptance

- [x] An edit to the target's manifests, committed and `gitea-push`ed, is what the next Experiment run deploys
- [x] With `GIT_SERVER=github` the Experiment still runs
- [x] chaos-hub 04 is updated if this changes its premise

## Comments

2026-12-22 — Found while verifying 19: the Experiment cannot run on 3.x yet.
Its `install-application` step runs as `litmus:argo-chaos`, which may not
create namespaces or Deployments (`apps/apps/litmus/rbac.yaml` only grants
monitors and a `list`; its TODO says so). Applied by hand, the Workflow also
needs ChaosCenter's substitution of its templated label and the infra's
`workflows.argoproj.io/controller-instanceid`. Fix the RBAC here, since both
of this ticket's boxes need a run.

2026-12-22 — Done. The Experiment's steps clone a `repoURL` parameter (GitHub in
the checkout; `make set-gitops-repo` now rewrites `experiments/` too, so Gitea's
copy names Gitea) and apply the target and Locust from that clone; the raw GitHub
URLs are gone. `rbac.yaml` binds `argo-chaos` (the 3.x infrastructure's) to the
writes the target needs; the 2.x `ka0s-manifests` ConfigMap and its make target
are removed. The probes' timings became 3.x duration strings, without which no
fault started. Verified by applying the Workflow by hand (the label substituted,
the controller-instanceid added) on a Gitea-mode cluster: an annotation committed
only to Gitea reached the deployed front-end, and a full run succeeded with every
fault, cleanup and delete step. The `github` case ran the checkout's copy, which
clones GitHub's `wip`, on the same cluster rather than a rebuilt one: its clone,
install-application, load-test and pod-cpu-hog succeeded, then I stopped it, as
etcd's slow writes had control-plane leaders crash-looping and the host was low
on memory (the steps after are the Gitea run's, which completed).

Left for others: `check-benchmark` fails in every fault because `qps-test` sees
0 requests/s on front-end's `/` (13 makes Locust drive it); the weak flavour's
catalogue returns 500 during pod-delete, as intended. Launching runs from
ChaosCenter instead of by hand is not automated. `experiment_cron.yaml` still
uses 2.x's `litmus-app-deployer` and was not touched.
