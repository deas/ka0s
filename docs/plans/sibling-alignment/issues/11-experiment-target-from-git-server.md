# 11 — The Experiment's target comes from the Git Server

Status: ready-for-agent
Blocked by: 10

The sock-shop Experiment deploys its target's manifests from the Git Server
and Tracked Branch instead of a hardcoded GitHub clone, so ChaosHub, target and
Flux config come from the same commit.

## Acceptance

- [ ] An edit to the target's manifests, committed and `gitea-push`ed, is what the next Experiment run deploys
- [ ] With `GIT_SERVER=github` the Experiment still runs
- [ ] chaos-hub 04 is updated if this changes its premise

## Comments

2026-12-22 — Found while verifying 19: the Experiment cannot run on 3.x yet.
Its `install-application` step runs as `litmus:argo-chaos`, which may not
create namespaces or Deployments (`apps/apps/litmus/rbac.yaml` only grants
monitors and a `list`; its TODO says so). Applied by hand, the Workflow also
needs ChaosCenter's substitution of its templated label and the infra's
`workflows.argoproj.io/controller-instanceid`. Fix the RBAC here, since both
of this ticket's boxes need a run.
