# Workflow

The root [`Makefile`](../Makefile) is the front door: `make` lists every
target. This doc describes the few **loops** people and agents actually run,
each as a short sequence of steps, in the shape the siblings'
`docs/workflow.md` uses. Terms follow [`CONTEXT.md`](../CONTEXT.md): the
**Main checkout** owns the running cluster, the **Tracked Branch** is what
the cluster follows, the **Git Server** is where it reads the repo from.

Every loop says:

- **Acts on** — which cluster or Git Server it changes.
- **Main checkout only** — *yes* when it acts on the cluster or a Git
  Server. Any other checkout (a worktree, a second clone) has no tofu state,
  and would build a second cluster under the same name.
- **Needs** — what must be in place first.
- **Done when** — the end state you can observe.

**Which kube context.** No loop relies on the current kube context: other
kind clusters share the kubeconfig, and any of them may be current. `make
test`, `tools/` and the targets that call `kubectl` act on
`kind-$KIND_CLUSTER` (`kind-ka0s`; `kind-ka0s-proxy` with `ENV=local-proxy`).

## Static checks

**Purpose:** catch mistakes before a commit, without a cluster.
**Acts on:** nothing.
**Main checkout only:** no — the one loop any checkout runs end to end.
**Needs:** the tools (`make install-tools`).

```sh
make fmt          # tofu fmt --check
make lint         # go vet, tflint
make validate     # kubeconform every manifest and kustomize overlay
make test-unit    # unit tests, incl. the Tracked Branch guard
make test-prom-rules  # promtool unit tests of the PrometheusRules
```

**Done when:** all of them pass. CI runs the same: the Pull Request
workflow runs `make fmt`, `make lint`, `make test-unit` and
`make test-prom-rules`; the test
workflow runs `tools/validate.sh`.

The unit tests include the **Tracked Branch guard**: on every branch,
worktrees included, the four Tracked Branch settings must name `main`, the
only long-lived branch ([ADR 0004](./adr/0004-main-only-branch.md)). They
are the `FluxInstance`'s `spec.sync.ref` in each Env, the ChaosHub's
`HUB_BRANCH` (`apps/apps/litmus-connect/job.yaml`) and the sock-shop
Experiment's `appBranch`.

They also include the **doc-targets check**: every `make` invocation in
README.md, AGENTS.md, `.github/copilot-instructions.md` and `docs/*.md`
must name a target that the root or `tf/` Makefile documents with `##`
(`test/doc_targets.go`). Plans under `docs/plans/` are dated records and
are not checked.

## Bring up

**Purpose:** a cluster from nothing — kind node, cilium, Flux Operator,
Gitea, `FluxInstance` — that then manages itself from git.
**Acts on:** a new kind cluster `ka0s`, and its in-cluster Gitea.
**Main checkout only:** yes.
**Needs:** the tools and Docker. No key, no cloud account.

```sh
make cluster-up    # reads GIT_SERVER: gitea (default), github or a repo URL
make test          # the Baseline check
```

**Done when:** `make test` passes — every Flux `Kustomization`,
`HelmRelease` and source Ready, a connected Chaos Infrastructure, the
ChaosHub listing this repo's Experiments, and no alert firing except
`Watchdog` (the Baseline, `CONTEXT.md`).

How it works:

- `cluster-up` drives the OpenTofu module in [`tf/`](../tf) in workspace
  `default` (`tf/local.tfvars`, plus the optional, gitignored
  `tf/terraform.tfvars`). The engine is `make -C tf apply`; `make
  cluster-up` wraps it, then starts `make cloud-provider-kind` (the
  host-side LoadBalancer helper every kind cluster here shares) and adds
  Gitea's push hook.
- With Gitea, OpenTofu pushes the current branch's **committed** state there
  as `main` before Flux starts: commit first.
- With `GIT_SERVER=github` the cluster runs GitHub's `main`, the Release,
  not the checkout.
- `make cluster-urls` prints the UIs behind the Gateway with their logins.

`make test` waits up to 20 minutes for the Baseline
(`BASELINE_SETTLE_TIMEOUT=30m make test` changes that) and passes as soon as
it holds.

`make cluster-proxy-up` brings up the `local-proxy` Env instead: its own
tofu workspace and its own cluster, `ka0s-proxy`. It has no Baseline yet
(networking 02).

## Change

**Purpose:** get a committed change onto the running cluster and check it.
**Acts on:** the Git Server the cluster reads (Gitea by default), and
through Flux the cluster.
**Main checkout only:** yes.
**Needs:** a cluster from Bring up.

```sh
# edit manifests, commit, then:
make gitea-push    # the current branch's commits, to the in-cluster Gitea
make test          # the Baseline still holds
```

**Done when:** the Kustomizations are Ready at the new revision and `make
test` passes. Gitea shows Flux's sync result as a commit status on each
commit.

`gitea-push` pushes the current branch, whatever its name, as the Tracked
Branch `main` through a temporary clone (`tools/gitops-push`) that rewrites
the repo URLs to Gitea's; your checkout and GitHub keep the GitHub URL. The
push hook makes Flux sync at once. Flux, the ChaosHub and an Experiment's
target all read that one commit. Unreleased work reaches a cluster only this
way: a cluster that reads GitHub (`GIT_SERVER=github`) runs GitHub's `main`.
Another Git Server: `make gitops-push PUSH_URL=… REPO_URL=…`.

Three checked-in files are generated. After editing their sources, run
the target and commit the result with the change: `make
render-app-manifests` (the sock-shop flavours, which an Experiment applies
from the Git Server), `make create-dashboard-configmaps`, and `make
generate-docs` (`tf/README.md`'s inputs and outputs, after changing a
variable or output in `tf/`).

State changes go through this loop, not `kubectl apply` (`AGENTS.md`). To
make every file name another repo, `make set-gitops-repo NEW_URL=…`.

## Release

**Purpose:** publish what the cluster has proven: GitHub's `main` is the
Release ([ADR 0004](./adr/0004-main-only-branch.md)).
**Acts on:** GitHub's `main`, and every cluster that reads it.
**Main checkout only:** yes — `make test` needs its cluster.
**Needs:** the change committed on local `main` and pushed to Gitea (Change).

```sh
make test               # the Baseline holds on what Gitea serves
git push origin main
```

**Done when:** `origin/main` is the commit `make test` passed on, and CI is
green on it.

`main` is the only long-lived branch: work on it or on a short-lived branch
(a worktree's) that joins it. The one rule: `make test` passes before `git
push origin main`.

## Tear down

**Purpose:** remove the cluster and forget its OpenTofu state, so the next
Bring up starts clean.
**Acts on:** the cluster, and its Gitea with it.
**Main checkout only:** yes.
**Needs:** the Main checkout's tofu state.

```sh
make cluster-down
```

**Done when:** `kind get clusters` no longer lists `ka0s`, and
`kubectl config get-contexts` no longer lists `kind-ka0s`.

`cluster-down` runs `make -C tf quick-destroy` in the Env's workspace: it
removes the kind node, then the state — faster than `tofu destroy`. Then
`tools/forget-kube-context` drops the `kind-ka0s` context, cluster and user
from the kubeconfig, and unsets the current context if it was that one.

## Operate

Not a loop: tools for looking at a running cluster (Main checkout only).

- `make cluster-urls` — the UIs behind the Gateway, with their logins;
  `make open-app` opens the Litmus portal.
- `make litmus-login` — the ChaosCenter admin user and its generated
  password.
- `make prom-query Q='<PromQL>'` — one query against Prometheus.
- `make image-summary` — the images running.
- `make all-loadbalancer-services` — the LoadBalancer Services and their
  IP:port.

Every other target (keys, the proxy's CA, MongoDB, …) is one-off setup or
debugging: `make` lists them with a line each.
