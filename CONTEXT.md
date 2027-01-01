# ka0s

A chaos-engineering environment: Flux deploys LitmusChaos, the observability it
needs and the workloads it breaks, from this repo, on a local cluster first.
Sibling of `flux-conductr` and `argocd-conductr`; the three share this language
where the concepts match.

## Language

### Chaos

**Experiment**:
A chaos scenario served from this repo's ChaosHub: a sequence of Faults run
against a target workload, with probes that judge whether it held up.
_Avoid_: workflow, scenario (when you mean the hub item), chaos test

**Fault**:
One kind of injected failure (pod delete, network latency, CPU hog) that an
Experiment composes.
_Avoid_: chaos experiment (the Litmus 2.x name), chart

**ChaosHub**:
The catalogue of Experiments and Faults that ChaosCenter reads from a Git
remote; this repo is one, read from the Git Server's Tracked Branch.
_Avoid_: hub (alone), chart repo

**Chaos Infrastructure**:
The execution plane that runs Experiments on a cluster, registered with
ChaosCenter under a server-issued identity. Without a connected one, nothing
executes chaos.
_Avoid_: agent, delegate, subscriber (when you mean the whole plane)

**ChaosCenter**:
The Litmus control plane: portal, API and the store of Experiments and their
runs.
_Avoid_: portal (when you mean more than the UI), Litmus (when you mean this part)

**Steady State**:
The measured normal behaviour of a target workload that an Experiment's probes
check before, during and after its Faults. A property of the target, not of
the platform.
_Avoid_: baseline, healthy

### Health

**Baseline**:
The state a fresh clone plus only the documented Out-of-git Inputs reaches by
itself: every Flux `Kustomization`, `HelmRelease` and source `Ready` on the
commit the Git Server has, a connected Chaos Infrastructure, the ChaosHub listing this repo's Experiments,
and no alert firing except `Watchdog`, with no
accepted stragglers. Says nothing about any workload's Steady State.
_Avoid_: known stragglers, mostly green, steady state

**Out-of-git Input**:
Something the Baseline needs that a clone cannot carry: only the SOPS GPG key,
plus a GitHub deploy key when GitHub is the Git Server. Never a cloud account.
_Avoid_: prerequisite, credentials (when you mean the whole set)

**Env**:
The set of bootstrap manifests a cluster starts from, naming what the cluster
looks like: `local`, which has the Baseline, or `local-proxy`, behind an HTTP
proxy with a custom CA, which has none yet.
_Avoid_: environment, stage

### Git

**Git Server**:
The remote the cluster reads this repo from: Flux (its config), ChaosCenter
(the ChaosHub) and the Experiments it runs (their target's manifests): the
in-cluster Gitea by default, GitHub or another
URL when chosen at cluster creation. Unreleased work reaches the cluster only
through Gitea, which receives the checked-out branch as `main`.
_Avoid_: origin, upstream (when you mean the one Flux reads)

**Tracked Branch**:
The branch on the Git Server the cluster reads: `main`. Git names it, and it
does not change with the branch a human works on.
_Avoid_: gitops branch, sync branch, working branch

**Release**:
`git push origin main`, after the Baseline passed on the cluster. It is an
ordinary fast-forward: `main` is the only long-lived branch.
_Avoid_: squash, publish

**Sync Rehearsal**:
Applying everything an Env's Flux objects and the sock-shop Experiment deploy,
the way a sync from scratch would, to a throwaway API server with no
controllers. Passing proves the API server accepts it, not that it runs:
evidence short of the Baseline, never a substitute for it. Runs no Fault.
_Avoid_: dry-run, e2e test, integration test, chaos test

**Main checkout**:
The human's clone of the repo; the only copy that owns the running cluster
and its state (tofu state, `tf/terraform.tfvars`, private keys). An agent's
worktree beside it owns none of that.
_Avoid_: primary repo, main worktree, Lane

### Work

**Plan**:
One theme of work: a spec plus its Tickets.
_Avoid_: feature, epic, PRD (unless a skill calls it that)

**Ticket**:
One piece of work in a Plan, small enough for one agent to claim, with
acceptance criteria and a status.
_Avoid_: issue, task, story

**Backlog**:
The Tickets in `docs/backlog/`; the loose ends in `docs/TODO.md` are frozen.
_Avoid_: todo list, wishlist

### Components

**Core Component**:
A component the cluster always runs because the platform needs it. Any other
component is on only while a claimed Ticket backs it.
_Avoid_: default component, standard stack

**Shared Component**:
A component this repo and a sibling both run; pinned to the same exact version
in both.
_Avoid_: common component

**Trial**:
A component or flow on the cluster that a claimed Ticket backs but the Baseline
does not depend on (e.g. Doom). It comes up with every cold rebuild, yet the
cluster is healthy without it. It may graduate to Core Component.
_Avoid_: experiment (in the sibling sense), optional, beta
