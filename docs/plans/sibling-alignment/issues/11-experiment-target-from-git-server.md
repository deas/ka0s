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
