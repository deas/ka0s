# AGENTS.md

## What this repo is

`ka0s` is a **Chaos Engineering environment** built around
[LitmusChaos](https://litmuschaos.io/), deployed GitOps-style with **Flux** onto a
`kind` cluster bootstrapped by **OpenTofu**. There is almost no application code here —
the repo is mostly Kubernetes manifests (Kustomize + Flux `HelmRelease`), OpenTofu, and
a handful of shell scripts. The repo also **acts as a LitmusChaos ChaosHub**
(`experiments/`, `faults/` — see [docs/chaoshub.md](docs/chaoshub.md)).

Derived from [flux-conductr](https://github.com/deas/flux-conductr). The layout and
workflow follow the sibling [argocd-conductr](https://github.com/deas/argocd-conductr)
repo, which is the same idea on Argo CD; the `envs/` + `apps/infra` + `apps/apps` shape
and the `docs/plans/` tracker come from there.

What "aligned with the siblings" means is fixed by `flux-conductr`'s ADR 0001 and
applies here: a shared language ([CONTEXT.md](CONTEXT.md)), a Baseline of the same
shape, and Shared Components pinned to the same exact versions; not shared code.
`flux-conductr` is the reference for GitOps mechanics, `argocd-conductr` where it has
no answer. Decisions that differ on purpose are ADRs in [docs/adr/](docs/adr/).

**Versions:** latest stable release, exact pin, everywhere (charts, `.tool-versions`,
kind node image, Flux). Shared Components carry the siblings' exact version; a bump in
one repo files a Ticket in the others. ka0s is the reference for litmus. Upgrades are a
human's call, not automated.

State is changed **declaratively**: edit manifests, commit, let Flux reconcile. Do not
`kubectl apply` to mutate cluster state except during initial bootstrap, or where a
manifest provably cannot be committed (the Litmus execution plane — see below).

## Guiding principles

As in the siblings: speed and security come first; stability follows from
them. **Build for change** is how we get all three.

- **Speed** (agility): short cycles from localhost to production. Prefer small,
  reversible changes over long preparation.
- **Security**: never traded for speed. If the two conflict, find a faster
  secure way or ask a human maintainer.
- **Stability**: comes from small changes and fast recovery, not from slowing
  down. Accept a recoverable outage; never accept data loss.
- **Build for change**: the next change should be cheap and safe. Keep parts
  small, simple and replaceable, and carry old systems forward in steps rather
  than rewriting them. Don't build for imagined futures: simple code is easier
  to change than flexible code.

## Repository layout

- `envs/<env>/` — the Flux entrypoint. **Bootstrap manifests only**; no component
  config lives here. `kustomization.yaml` lists `flux-system/`, `infrastructure.yaml`
  and `apps.yaml`. `flux-system/` holds Flux itself (ADR 0002): `flux-operator.yaml`
  (the Flux Operator chart and version) and `flux-instance.yaml` (the `FluxInstance`:
  Flux's exact version, components and sync source). `infrastructure.yaml` and
  `apps.yaml` declare the Flux `Kustomization` CRs, **one per component**, with their
  `dependsOn` ordering and `postBuild.substitute` variables.

  Envs: `local` (default), `local-proxy` (its `FluxInstance` patches
  `HTTPS_PROXY`/`NO_PROXY` and a `ca-certs` ConfigMap mount into the flux controllers). There is no `production`: ka0s is one
  cluster with no stages.

- `apps/infra/<component>/` — platform components: `sources`, `observability`, `istio`,
  `gateway-api` (the CRDs), `gateway` (the `Gateway` and the UIs' `HTTPRoute`s), `gitea`,
  `metrics-server`, `cilium`. One directory per component, no `base|lib|common|local` tiers.
  A component gets an `envs/<class>/` overlay only when it actually varies per cluster —
  none currently do.

- `apps/apps/<app>/` — workloads: `litmus`, `monitoring`, `loadtest` (Locust, Core: it
  browses sock-shop through the Gateway all the time; its locustfile is a
  `configMapGenerator` source), `doom` (a Trial, CONTEXT.md: it comes up with every cold
  rebuild, and no Core Kustomization depends on it), `litmus-connect` (see below),
  `sock-shop` as `base/` + `flavours/{weak,resilient}/`, and `astronomy-shop`, which is
  **dormant**: no env declares a Kustomization for it until the Backlog decides its fate
  (sibling-alignment 21).

- `experiments/`, `faults/` — the ChaosHub. **The directory names are the contract**;
  do not restructure them. See [docs/chaoshub.md](docs/chaoshub.md).

- `app-manifest/` — pre-rendered sock-shop, applied by the chaos workflow. Regenerate
  with `make render-app-manifests`.

- `test/` — the Baseline check (Go, Ginkgo), ported from flux-conductr: a pure
  verdict (`baseline.go`) with unit tests, and the live gather (`cluster_test.go`, and
  `chaoscenter_test.go`, which asks ChaosCenter through the Gateway); and the
  Sync Rehearsal (`rehearsal*.go`, rendering with `tools/render-env.sh`).

- `tools/` — helper Bash scripts (`validate.sh`, `render-env.sh`, `rehearse-commit`, `run-experiment`, `record-session`, `record-from-clone`, `gitea`, `gitops-push`,
  `cloud-provider-kind`, `gen-keys.sh`, …).

- `tf/` — the OpenTofu module: the cluster-lifecycle **engine**. The root `Makefile`'s
  `cluster-*` targets are the human front door that wrap it.

- `assets/*.sh`, `*.cast`, `*.gif` — the README's recordings: scripted sessions,
  what asciinema recorded, and the GIFs rendered from it (`docs/workflow.md`).

- `assets/litmus/` — standalone `ChaosEngine`s and old UI-exported workflows. Dev
  scratch, **not** hub content.

## Bootstrap: one entrypoint

The root `Makefile` is the front door. Its **Clusters** section brings everything up
from scratch (kind → cilium → Flux, plus cloud-provider-kind on the host) by driving the OpenTofu module in `tf/`,
selecting the right `tofu` workspace and tfvars per env so callers never run
`tofu workspace` directly.

```sh
cp tf/sample.tfvars tf/terraform.tfvars   # optional; tf/local.tfvars is the env default
make cluster-up                            # ENV=local, tofu workspace "default"
make cluster-proxy-up                      # ENV=local-proxy, its own workspace + cluster
make cluster-urls                          # every UI behind the Gateway, with its login
make open-app                              # Litmus portal through the Gateway
make cluster-down                          # tear down the current ENV
```

`tf/` is the engine — `make -C tf apply` still works if you know what you are doing.
`ENV=local` deliberately stays on the `default` tofu workspace so pre-existing state
keeps working; other envs get their own workspace **and** their own
`kind_cluster_name`, so they coexist as separate docker containers.

### The Git Server and the Tracked Branch

The cluster reads the repo from the **Git Server** (CONTEXT.md), chosen at
cluster creation by `GIT_SERVER`, as in flux-conductr:

- `gitea` (default): the in-cluster Gitea (`apps/infra/gitea`). Bring-up and
  `make gitea-push` send the checked-out branch's **committed** state there as
  `main`, with the repo URLs rewritten to read Gitea (`tools/gitops-push`, in a
  temporary clone; your checkout and GitHub keep theirs). Gitea's push hook calls
  the `gitea-push` Flux `Receiver`, so Flux syncs at once, and each sync result
  shows as a commit status in Gitea. `tools/gitea login` prints the admin login
  (a local throwaway).
- `github`: the cluster runs GitHub's `main`, the Release, not the checkout.
- a repo URL: Flux reads that; `make gitops-push PUSH_URL=... REPO_URL=...` pushes there.

`main` is the only long-lived branch and the Tracked Branch (ADR 0004). Four
settings name it: the `FluxInstance`'s `spec.sync.ref` in each Env, `HUB_BRANCH`
in `apps/apps/litmus-connect/job.yaml` and `appBranch` in
`experiments/sock-shop/experiment.yaml`. Every branch and worktree carries them
naming `main`, and a unit check (`test/tracked_branch.go`) fails when one names
another branch. Unreleased work reaches a cluster only through Gitea.

### What OpenTofu does, and why

`tf/` installs only the **bare minimum** Flux cannot install itself, then hands over:

1. `kind_cluster` — CNI and kube-proxy are disabled when `cilium_helmrelease_path` is
   set; kubeadm patches bind controller-manager/scheduler/etcd/kube-proxy metrics to
   `0.0.0.0` so kube-prometheus can scrape them.
2. `helm_release.cilium` — installed directly by OpenTofu because there is no CNI yet.
   Its version and values are **parsed out of
   `apps/infra/cilium/release-cilium.yaml`** (`local.cilium_*` in `tf/main.tf`) so the
   Flux HelmRelease stays the single source of truth. OpenTofu strips the
   ServiceMonitors since the Prometheus CRDs do not exist yet — note that `merge` is
   **shallow**, so the injected `hubble` key replaces the repo's whole hubble block,
   not just the ServiceMonitor fields. It therefore runs with hubble at chart defaults
   until Flux adopts the release.

   OpenTofu also injects `k8sServiceHost`/`k8sServicePort`: with kube-proxy disabled
   nothing programs the `10.96.0.1` kubernetes ClusterIP yet, so the agent's init
   container otherwise hangs on `dial tcp 10.96.0.1:443: i/o timeout`. It points at
   `<cluster>-control-plane`, which resolves through docker's embedded DNS —
   single-node only, which is all this module creates.

   **Those two keys also live in the HelmRelease**, as
   `k8sServiceHost: ${cluster_name}-control-plane` with `cluster_name` supplied by
   `postBuild.substitute` in `envs/<env>/infrastructure.yaml`. That is not
   belt-and-braces: kube-proxy stays disabled for the cluster's whole life, so the
   ClusterIP is only ever programmed *by cilium*. When Flux adopts the release it
   upgrades with the repo's values, and without these keys the restarting agent
   deadlocks trying to reach the apiserver through the ClusterIP its own absence
   unprogrammed — killing the CNI and, four layers downstream, litmus. A new env must
   add its own `cluster_name`. See
   `docs/plans/networking/issues/05-flux-adoption-drops-k8sservicehost.md`.
3. optional coredns patching, via `github.com/deas/terraform-modules` (pinned ref).
4. `terraform_data.flux_operator` and `kubectl_manifest.flux_instance` — the Flux
   Operator chart (a one-time `helm install`, skipped when the release exists; Flux
   owns it after that, tooling-dx 08) and the `FluxInstance`, both **read from**
   `envs/<env>/flux-system/` (`var.flux_system_path`), plus `var.bootstrap_path`'s
   manifests (local-proxy's `ca-certs`) before the `FluxInstance`. Its sync URL is
   set to the Git Server (`var.git_server`).
5. With `git_server = "gitea"`: `helm_release.gitea` (read from
   `apps/infra/gitea/release-gitea.yaml`), the first `tools/gitea push`, the Receiver's
   token and the commit-status token, all before the `FluxInstance`.

From there Flux reconciles `envs/<env>/`, including `flux-system/`.

### Flux is self-managing — patching live objects is pointless

The Flux Operator installs Flux from the `FluxInstance`, and Flux reconciles
`envs/<env>/flux-system/` like any other path, so the operator, the `FluxInstance` and
its sync `GitRepository` are all reapplied from git. A Flux upgrade is one edit of
`spec.distribution.version` (in step with flux-conductr); patching the live sync URL
reverts unless you change it in git (on Gitea, `make gitea-push` rewrites it for you).

### Ordering: one Kustomization per component

`envs/<env>/{infrastructure,apps}.yaml` declare a Flux `Kustomization` per component
with `dependsOn`, replacing the older two-phase `infra-controllers` → `infra-configs`
split. Load-bearing edges:

- everything infra depends on `infra-sources` (the `HelmRepository`s)
- `infra-cilium`, `infra-metrics-server`, `litmus` and `monitoring` depend on `infra-observability`, which owns
  the `ServiceMonitor`/`PodMonitor` CRDs from kube-prometheus-stack
- `infra-istio` depends on `infra-gateway-api` (the CRDs); `infra-gateway` depends on
  `infra-istio`, `infra-observability` and `infra-gitea` (istiod, and its routes' namespaces);
  `litmus` depends on `infra-gateway-api` too (its portal's `HTTPRoute`)

`apps/apps/sock-shop` deliberately gets **no** Kustomization — the chaos workflow
deploys and removes it. It is meshed (its Namespace has `istio-injection: enabled`,
ADR 0003), which relies on cilium's `socketLB.hostNamespaceOnly: true`; Kiali reads
kube-prometheus-stack's Prometheus.

`postBuild.substitute` is only on `infra-cilium`, whose release reads `cluster_name`
(a new env must set its own). Flux substitutes in strict mode, so a literal `$VAR` in a
manifest there fails the whole Kustomization: opt that resource out with
`kustomize.toolkit.fluxcd.io/substitute: disabled`.

## Currently disabled components

Kept in-tree but commented out of their kustomizations, each with the reason inline:

| Component | Where | Why |
|---|---|---|
| eventrouter (+ its PodMonitor) | `apps/infra/observability`, `apps/apps/monitoring` | `gcr.io/heptio-images/eventrouter:latest` 403s — Heptio's registry is gone and the project is archived. Needs a replacement, not a retag. Tracked in `docs/plans/observability/`. |

Since ordering is per-component, one ImagePullBackOff now holds only its own
Kustomization non-ready instead of all of infra plus everything downstream.

## Flux connects the Litmus execution plane

3.x split ChaosCenter (control plane, deployed by Flux) from the **Chaos
Infrastructure** (execution plane), whose subscriber manifest ChaosCenter generates
per infrastructure with a server-side id and access key. It cannot be committed, so a
Flux-managed Job connects it (ADR 0001): `apps/apps/litmus-connect`, its own
`litmus-connect` Kustomization after `litmus`. TTL'd, it runs again on every reconcile
and does nothing when connected. It generates the admin password into the
`litmus-admin` Secret (`make litmus-login`), rotates the default to it, registers the
`ka0s` infrastructure and applies its subscriber manifest when none is active, and
points the `ka0s` ChaosHub at the Git Server's Tracked Branch. `make test` checks both.

The registration is server-side state the Job keeps in line, so never connect by hand.
The traps behind it are in [docs/chaos-infrastructure.md](docs/chaos-infrastructure.md).

## Workflow: the loops

The root Makefile's workflow is five loops, each described in
[`docs/workflow.md`](docs/workflow.md) (what it acts on, needs, and when it
is done); `make` lists every target.

| Loop | Core commands | Main checkout only |
| --- | --- | --- |
| Static checks | `make fmt`, `make lint`, `make validate`, `make test-unit`, `make test-prom-rules`, `make rehearsal` (what CI runs) | no |
| Bring up | `make cluster-up` → `make test` (`GIT_SERVER=gitea` by default, `github` or a repo URL) | yes |
| Change | commit → `make gitea-push` (Sync Rehearsal, then push; `REHEARSAL=skip` overrides) → `make test` (another Git Server: `make gitops-push`) | yes |
| Release (human only) | `make test` → `git push origin main` (the one rule: `make test` passes first) | yes |
| Tear down | `make cluster-down` | yes |

When you add, rename or remove a target a loop uses, update
`docs/workflow.md` in the same commit.

## Common commands

| Command | Purpose |
| --- | --- |
| `make` | List available targets (sectioned; prints key variables) |
| `make install-tools` | Install pinned tools via `mise` |
| `make cluster-up` | Bring up the `ENV` cluster — wraps OpenTofu in `tf/` |
| `make cluster-proxy-up` | Bring up the proxy/custom-CA variant |
| `make cluster-down` | Tear down the `ENV` cluster |
| `make cluster-urls` | List the UIs behind the Gateway, one listener each, with their logins |
| `make open-app` | Open the Litmus portal |
| `make gitea-push` | Rehearse HEAD, then push the current branch's commits to the in-cluster Gitea (the edit loop) |
| `make gitops-push` | Push to another Git Server (`PUSH_URL`, `REPO_URL`) |
| `make run-experiment` | Start the sock-shop Experiment (`APP_FLAVOR=weak\|resilient`) without ChaosCenter; about 15 minutes |
| `make record-*` / `render-recordings` | Record the README's sessions on the live cluster / render them to GIFs |
| `make litmus-login` | Print the ChaosCenter admin user and its generated password |
| `make litmus-mongo-login` / `litmus-mongo-shell` | Print the litmus MongoDB root login / open `mongosh` on its replica set |
| `make prom-query Q='<PromQL>'` | Run one PromQL query through the apiserver proxy |
| `make all-loadbalancer-services` | LoadBalancer Services and their IP:port |
| `make render-app-manifests` | Re-render `app-manifest/` from the sock-shop overlays |
| `make generate-docs` | Regenerate `tf/README.md`'s inputs/outputs tables (terraform-docs) |
| `make test` | The Baseline check against `kind-$KIND_CLUSTER` (from the `ENV`'s tfvars; `BASELINE_SETTLE_TIMEOUT`, default 20m) |
| `make test-unit` | Unit tests: the Baseline check's, the Tracked Branch guard, the doc-targets check (no cluster; CI gate) |
| `make test-prom-rules` | `promtool` unit tests of the PrometheusRules (`test/prom-rules/`; no cluster; CI gate) |
| `make rehearsal` | The Sync Rehearsal (CONTEXT.md): what Flux and the sock-shop Experiment deploy, per Env, applied to a throwaway API server (no cluster; CI gate) |
| `make validate` | `tools/validate.sh` — every YAML file parses, every kustomize overlay builds |
| `make fmt` | `tofu fmt --check --recursive` (CI gate) |
| `make lint` | `go vet ./...` and `tflint --recursive` (CI gate) |

To check a single overlay instead of all of them:

```sh
kustomize build apps/infra/observability --load-restrictor=LoadRestrictionsNone
```

### Generated-from-directory ConfigMaps

Checked in but produced from a directory by a make target — edit the source files,
re-run the target, commit the result:

```sh
make create-dashboard-configmaps           # dashboards/sock-shop -> apps/infra/observability/configmap-dashboards-sock-shop.yaml
make render-app-manifests                  # apps/apps/sock-shop/flavours/* -> app-manifest/
make generate-docs                         # tf/*.tf -> tf/README.md's inputs/outputs tables
```

Grafana picks dashboards up via the sidecar label — the dashboard target reminds you to
add it manually.

## CI

- `pr.yml` (PRs + push to main): `make fmt`, `make lint`, `make test-unit` and
  `make test-prom-rules`.
- `test.yaml`: `./tools/validate.sh` and `make rehearsal`.

Tools are provisioned with `jdx/mise-action`, so CI and localhost resolve the same
binaries. The live Baseline check, `make test`, needs a cluster and runs locally, as in
the siblings.

## Tooling & environment

**`mise` is the only tool manager**, locally and in CI: `make install-tools` installs
everything pinned in `.tool-versions` (`sops`, `tflint`, `opentofu`, `flux2`,
`kustomize`, `yq`, `helm`, `go`, `kubectl`, `gh`, `promtool`, `terraform-docs`, `jq`,
`flux-operator`, the envtest API server, `asciinema`, `istioctl`). The shared
tools carry flux-conductr's exact pins; `istioctl` follows ka0s's own Istio version.
Two more follow what the cluster runs: `flux-operator` the chart in
`envs/*/flux-system/flux-operator.yaml`, envtest the kind node's minor version.
There is no nix flake. `make` and `docker` come from the host.

`validate.sh` wants **mikefarah `yq` (`yq-go`)**, not the python `yq` jq-wrapper — the
syntax differs and the script fails confusingly on the wrong one. `.tool-versions`
pins the right one.

### Version floors

`tf/variables.tf` pins the kind node image at **v1.36.4**, a Shared Component kept at
flux-conductr's version. The floors under it: Flux 2.9+ needs Kubernetes ≥ 1.33 (below
that the whole stack breaks, not just Flux).

## Proxy / custom CA support

A deliberate design point, not incidental. Proxy config has to be injected in several
places: kind and most tooling via `HTTPS_PROXY`/`HTTP_PROXY`/`NO_PROXY`; flux via
`spec.kustomize.patches` in `envs/local-proxy/flux-system/flux-instance.yaml`; litmus via
the chart's own `proxy:` block and `graphqlServer.volumes`, a patch on the `litmus`
HelmRelease in `envs/local-proxy/apps.yaml` (its `ca-certs` ConfigMap in `litmus` comes
from `make recreate-litmus-ca-res`). No runtime `kubectl patch` remains.

`local-proxy` has **no Baseline** until networking 02 gives `make test` a proxy to run
against: it passes the Sync Rehearsal, but nothing proves it live.

Custom CAs are overlaid into containers as a `ca-certs` ConfigMap generated from the
host's `/etc/ssl/certs/ca-certificates.crt` (`make create-ca-res` →
`target/manifest-ca-certs.yaml`, fed to OpenTofu as `bootstrap_path`). The Flux
Operator applies the `FluxInstance` patches when it installs the controllers, so the
first repo fetch already goes through the proxy.

## Access / ports

Every UI is a listener of the one `Gateway` (`apps/infra/gateway`), served by Istio
(ADR 0003), as in the siblings; its proxy's `LoadBalancer` Service gets an IP from
cloud-provider-kind (`tools/cloud-provider-kind`, started by `make cluster-up`, shared
with the siblings). `make cluster-urls` prints each with its login. Listeners: Litmus
portal `9091`, Grafana `3000`, Kiali `20001`, Hubble UI `8080`, Zipkin `9411`, Gitea `3030`, Locust `8089`, sock-shop
`8079` (while a run has it deployed). Routes of Components that come and go live with them:
Litmus's in `apps/apps/litmus`, Locust's in `apps/apps/loadtest`, sock-shop's in its manifest. A new UI gets a listener and
an `HTTPRoute`, not a `LoadBalancer` Service.

## Known rough edges

- Faults that touch a container's processes or filesystem (`disk-fill`, the hogs,
  network-loss) reach it through the containerd socket, the Experiment's `socketPath`
  parameter; litmus 3.x no longer needs `/var/run/docker.sock`.
- Open work is in `docs/plans/` and `docs/TODO.md` (below) and as `TODO` comments
  in-tree.

## Secrets

**SOPS** with GPG, as in flux-conductr: rules in `.sops.yaml` (`*.yaml`, only
`data`/`stringData` encrypted, fingerprint `98ADF6C1D6FA00692D8138C82CE94323EC77CD3B`).
Encrypt with `sops -e -i <file>` before committing any secret containing real
credentials. Keys come from `make gen-keys` (`tools/gen-keys.sh`, unprotected so Flux can
use the private one); `make import-keys` puts them in your keyring. The private ones in
`keys/` are gitignored; the public halves are tracked. Every Flux Kustomization decrypts
(a patch in `envs/<env>/kustomization.yaml`) with the `sops-gpg` Secret OpenTofu creates
from `keys/ka0s-priv.asc` (`sops_gpg_key_path`, the Out-of-git Input), empty without it.
Nothing enabled is encrypted, so the cluster needs no key. Never commit plaintext secrets,
private keys, `tf/terraform.tfvars` or tofu state. Secrets the cluster needs at bootstrap
(the Receiver token, the commit-status token) are created by OpenTofu, not committed.
The Sync Rehearsal would refuse an encrypted Secret, whose `sops` field the API server
does not know: teach `tools/render-env.sh` about it with the first one.

## Coding principles

When writing code, you MUST follow these principles:
- Code should be easy to read and understand.
- Keep the code as simple as possible. Avoid unnecessary complexity.
- Use meaningful names for variables, functions, etc. Names should reveal intent.
- Functions should be small and do one thing well. They should not exceed a few lines.
- Function names should describe the action being performed.
- Prefer fewer arguments in functions. Ideally, aim for no more than two or three.
- Only use comments when necessary, as they can become outdated. Instead, strive to make
  the code self-explanatory.
- When comments are used, they should add useful information that is not readily
  apparent from the code itself.
- Properly handle errors and exceptions to ensure the software's robustness.
- Use exceptions rather than error codes for handling errors.
- Consider security implications of the code. Implement security best practices to
  protect against vulnerabilities and attacks.
- Adhere to these 4 principles of Functional Programming:
  1. Pure Functions
  2. Immutability
  3. Function Composition
  4. Declarative Code
- Do not use object oriented programming.

## Worktrees

A worktree is one agent's own git worktree and short-lived branch of this
repo; the human keeps the Main checkout and merges what a worktree hands
back. Several agents can work here at once, each in its own worktree.
This repo's specifics:

- **Base `main`.** Worktrees are cut from `main`, the only long-lived branch
  (ADR 0004), and count as merged once in `main`. They carry its Tracked
  Branch settings unchanged.
- **Hand-back.** An agent's work ends as a pushed `feature-*` branch; the
  human opens the pull request against `main` and merges it. An agent never
  pushes `main` or a tag to GitHub, never force-pushes a branch it did not
  create, and never merges. The Release, `git push origin main`, is the
  human's.
- **Docker.** The cluster needs a rootful Docker daemon. With a rootless one,
  only the Static checks loop runs.
- **Single-runtime.** The cluster belongs to the Main checkout. Its
  OpenTofu state and the local `tf/terraform.tfvars` are gitignored and stay
  there, and the kind cluster names are fixed (`ka0s`, `ka0s-proxy`). A
  worktree has no state, so its `make cluster-up` would build a second
  cluster under the same name.
- **Per machine.** Other copies run on the same machine, in other accounts
  too, so no host port or `/tmp` path is fixed: port-forwards take a free
  port (`tools/host-port`), and the UIs are reached on the Gateway's
  LoadBalancer IP.
- **What a worktree runs:** the static checks, `make fmt`, `make lint`,
  `make validate`, `make test-unit`, `make test-prom-rules` and `make rehearsal`, and the generators
  (`make render-app-manifests`, `make create-dashboard-configmaps`,
  `make generate-docs`). Never
  from a worktree, unless a human says so: `make cluster-up`,
  `cluster-proxy-up`, `cluster-down`, `make test`, `gitea-push`,
  `gitops-push`, `run-experiment`, the `record-*` targets, `cloud-provider-kind`, `gh-add-deploy-key`, anything under
  `make -C tf`, and the targets that act on the Main checkout's running
  cluster (`cluster-urls`, `litmus-login`, `prom-query`, …).
- **Files.** Nothing is copied from the Main checkout: `keys/` private keys,
  the tofu state and `tf/terraform.tfvars` stay there on purpose, so there is
  no `.worktreeinclude` or setup script.

## Agent skills

### Issue tracker

Plans and Tickets live under `docs/plans/<slug>/` (`spec.md` + `issues/NN-<slug>.md`), the
Backlog in `docs/TODO.md` — no external tracker. See
[docs/agents/issue-tracker.md](docs/agents/issue-tracker.md).

Current themes: `chaos-hub`, `chaos-execution`, `sock-shop`, `observability`,
`networking`, `tooling-dx`, `ci-testing`, `secrets`, `sibling-alignment`.

### Triage labels

Values of a Ticket's `Status:` line, plus `claimed @<name>` and `done`. See
[docs/agents/triage-labels.md](docs/agents/triage-labels.md).

### Domain docs

Single-context: `CONTEXT.md` + `docs/adr/` at the repo root. Use the glossary's terms;
"Experiment" means a Litmus chaos experiment here, and the siblings' sense is "Trial". See [docs/agents/domain.md](docs/agents/domain.md).
