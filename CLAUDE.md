# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

`ka0s` is a Chaos Engineering environment built around [LitmusChaos](https://litmuschaos.io/), deployed
GitOps-style with Flux onto a `kind` cluster bootstrapped by Terraform. There is almost no application
code here — the repo is mostly Kubernetes manifests (Kustomize + Flux `HelmRelease`), Terraform, and a
handful of shell scripts. The repo also **acts as a LitmusChaos ChaosHub** (see `experiments/`, `faults/`).

Derived from [flux-conductr](https://github.com/deas/flux-conductr); layout follows the upstream
`flux2-kustomize-helm-example` conventions.

## Toolchain

`nix` + `direnv` provide the tools (`.envrc` → `flake.nix`, devenv-based): terraform, flux, helm,
kustomize, kubectl, istioctl, gh, babashka, gnumake, grafana-loki, plus `kubeconform` and `yq-go` for
`scripts/validate.sh`. Not required, but everything below assumes those binaries are on `PATH`.

`validate.sh` wants **mikefarah `yq` (`yq-go`)**, not the python `yq` jq-wrapper — the syntax differs and
the script fails confusingly on the wrong one. CI installs its own pinned yq/kustomize/kubeconform via
`.github/actions/tools`, independently of the flake.

### Version floors

Flux 2.9.x requires **Kubernetes ≥ 1.33**, which is why `tf/variables.tf` pins a 1.33 kind node image.
Dropping below that breaks the whole stack, not just Flux.

## Commands

```sh
make                      # help — the default target lists everything
make fmt                  # terraform fmt --check --recursive  (CI gate)
make lint                 # tflint --recursive                 (CI gate)
make validate             # ./scripts/validate.sh — kubeconform every manifest + kustomize overlay
```

`scripts/validate.sh` is the closest thing to a test suite: it downloads Flux CRD schemas, `yq`-parses
every `*.yaml`, kubeconforms `clusters/**`, then `kustomize build`s **every** directory containing a
`kustomization.yaml` and pipes it through kubeconform. To check a single overlay instead of all of them:

```sh
kustomize build infrastructure/local/controllers --load-restrictor=LoadRestrictionsNone
```

Cluster lifecycle (from `tf/`, which has its own Makefile):

```sh
cp tf/sample.tfvars tf/terraform.tfvars   # then edit
make -C tf apply                          # terraform apply -auto-approve → kind + cilium + metallb + flux
make -C tf open-app                       # open Litmus portal via its LoadBalancer IP
make -C tf quick-destroy                  # docker stop/rm the kind node + rm tfstate
```

Alternative to Terraform, against an already-current kubecontext: `./scripts/flux-bootrap.sh`
(edit `scripts/flux-env.sh` first — it hardcodes owner/repo/branch/cluster path).

## Architecture

### Deployment flow

Terraform (`tf/`) creates the kind cluster and installs the **bare minimum** that Flux cannot install
itself, then hands everything else to Flux:

1. `kind_cluster` — CNI and kube-proxy are disabled when `cilium_helmrelease_path` is set; kubeadm patches
   bind controller-manager/scheduler/etcd/kube-proxy metrics to `0.0.0.0` so kube-prometheus can scrape them.
2. `helm_release.cilium` — installed directly by Terraform because there is no CNI yet. Its version and
   values are **parsed out of `infrastructure/lib/config/cilium/release-cilium.yaml`** (`local.cilium_*` in
   `tf/main.tf`) so the Flux HelmRelease stays the single source of truth. Terraform strips the
   ServiceMonitors from the values since the Prometheus CRDs don't exist yet — note that `merge` is shallow,
   so the injected `hubble` key replaces the repo's whole hubble block, not just the ServiceMonitor fields.
   Terraform also has to inject `k8sServiceHost`/`k8sServicePort`: with kube-proxy disabled nothing programs
   the `10.96.0.1` kubernetes ClusterIP yet, so the agent's init container otherwise hangs on
   `dial tcp 10.96.0.1:443: i/o timeout`. It points at `<cluster>-control-plane`, which resolves through
   docker's embedded DNS — single-node only, which is all this module creates.
3. metallb + optional coredns patching, via `github.com/deas/terraform-modules`.
4. `module.flux` — applies `var.flux_kustomization_path` (default `../clusters/local/flux-system`).

From there Flux reconciles `clusters/<cluster>/`.

Note that `clusters/local/` has **no** `kustomization.yaml`, so Flux auto-generates one from every `.yaml`
below it — including `flux-system/gotk-*.yaml`. That is what makes Flux self-managing: it reapplies its own
components and, critically, the `GitRepository` URL from `gotk-sync.yaml` on every reconcile. Patching that
URL live is therefore pointless; it reverts within a minute unless you change it in git.

### Currently disabled components

Kept in-tree but commented out of their kustomizations, each with the reason inline:

| Component | Where | Why |
|---|---|---|
| eventrouter (+ its PodMonitor) | `infrastructure/lib/observability`, `apps/common/monitoring` | `gcr.io/heptio-images/eventrouter:latest` 403s — Heptio's registry is gone and the project is archived. Needs a replacement, not a retag. |

This matters because `infra-controllers` runs with `wait: true`: one ImagePullBackOff holds the whole
Kustomization non-ready, which then blocks `apps` via `dependsOn`. Expect any "everything is green but the
Kustomization says *Reconciliation in progress*" symptom to come down to a single unhealthy pod.

Knative used to be in this table and no longer is. Two things had to happen: the operator moved 1.8.6 → 1.21.4,
and the literal `${NAME}` / `${REVISION_UID}` in the vendored manifest — which Flux's **strict** `postBuild`
envsubst rejects, failing the *entire* Kustomization rather than the offending resource — are now opted out
per-resource with `kustomize.toolkit.fluxcd.io/substitute: disabled` patches in
`infrastructure/lib/knative/kustomization.yaml`. Re-check that patch list with `grep -n '\$' operator-*.yaml`
on every bump.

**Do not jump Knative to 1.22.x** without also raising `kind_cluster_image`: the 1.22 operator refuses to start
with `kubernetes version "1.33.12" is not compatible, need at least "1.34.0-0"`.

### Manifest layering

Three trees, each with the same `base|lib` → `common` → per-cluster shape:

- `clusters/<name>/` — the Flux entrypoint. `flux-system/` holds `gotk-components.yaml` + `gotk-sync.yaml`
  (generated by flux — do not hand-edit) plus a `kustomization.yaml` that patches proxy env into the flux
  controllers. `infrastructure.yaml` and `apps.yaml` declare the Flux `Kustomization` CRs, their
  `dependsOn` ordering, and `postBuild.substitute` variables.
- `infrastructure/` — `lib/<component>/` are the reusable units (sources, observability, istio,
  istio-ingress, knative *(disabled)*, config/cilium, ww-gitops); `common/controllers` and `common/configs` compose
  them; `local/controllers` and `local/configs` overlay per-cluster. Flux runs **controllers before
  configs** (`infra-configs` `dependsOn: infra-controllers`).
- `apps/` — `base/sock-shop` → `common/weak-sock-shop` → `common/resilient-sock-shop` (the "resilient"
  overlay is just `replicas: 2` patched onto everything labelled `app=sock-shop`). `apps/common` composes
  litmus + knative + monitoring; `apps/local` adds `doom`.

All Helm repositories live in `infrastructure/lib/sources/` under namespace `flux-system`; every
`HelmRelease` elsewhere references them by `sourceRef` with `namespace: flux-system`.

Cluster variants: `local` (default), `local-proxy` (adds `HTTPS_PROXY`/`NO_PROXY` + a `ca-certs`
ConfigMap mount into the flux controllers), `production` (mostly a stub).

### The sock-shop scenario is deployed by the chaos workflow, not by Flux

`apps/common/kustomization.yaml` deliberately does **not** include sock-shop. Instead
`experiments/sock-shop/experiment.yaml` (an Argo `Workflow` run by Litmus) `kubectl apply`s
`app-manifest/{weak,resilient}-sock-shop.yaml` as its first step and deletes it at the end. Those files in
`app-manifest/` are **pre-rendered output of the `apps/common/*-sock-shop` overlays**, committed because
the litmus runner image has no `kustomize`/`git`. If you change the sock-shop overlays, regenerate them:

```sh
kustomize build apps/common/weak-sock-shop      > app-manifest/weak-sock-shop.yaml
kustomize build apps/common/resilient-sock-shop > app-manifest/resilient-sock-shop.yaml
```

(The committed files were rendered with an older kustomize, so a regen produces the same resource set in a
different order — expect a large but semantically empty diff.)

### ChaosHub layout (Litmus 3.x)

The repo root doubles as a ChaosHub. ChaosCenter clones it and reads exactly two trees; nothing else in
the repo is visible to it, and there is no manifest declaring the hub — the directory names *are* the
contract (`chaoscenter/graphql/server/pkg/chaoshub/`):

```
experiments/<name>/<name>.chartserviceversion.yaml   # required; missing => silently not listed
experiments/<name>/experiment.yaml                   # the Argo Workflow
experiments/<name>/experiment_cron.yaml              # optional CronWorkflow variant
experiments/icons/                                   # skipped by name when enumerating
faults/<category>/<category>.chartserviceversion.yaml  # spec.faults[] is summed for the fault count
faults/<category>/<category>.package.yaml
faults/<category>/<fault>/{<fault>.chartserviceversion.yaml,fault.yaml,engine.yaml}
```

The 2.x → 3.x rename was structural, not cosmetic: `charts/` → `faults/`, `workflows/` → `experiments/`,
the `generic` fault category → `kubernetes`, `spec.experiments` → `spec.faults` in a ChartServiceVersion,
and hub-served manifests use a fixed `metadata.name` instead of `generateName`. A hub that keeps the old
names does not error — it just reports zero faults and zero experiments.

`faults/ka0s/` is deliberately empty: the sock-shop experiment drives upstream `kubernetes` faults, which
`install-chaos-faults` pulls from `hub.litmuschaos.io/api/chaos/<version>?file=faults/kubernetes/experiments.yaml`.
Note that endpoint answers **200 with a plain-text error body** for a path that does not exist rather than
404ing, so a wrong version or path shows up as a `kubectl apply` parse error, not an HTTP failure.

`assets/litmus/` holds standalone `ChaosEngine`s and old UI-exported workflows. They are dev scratch, not
hub content — ChaosCenter never reads that directory.

### The Litmus execution plane is not GitOps-managed

3.x split ChaosCenter (control plane, deployed by Flux) from the **Chaos Infrastructure** (execution plane).
The Helm chart no longer ships the `ChaosEngine`/`ChaosExperiment`/`ChaosResult` CRDs, the argo workflow
controller, chaos-operator, chaos-exporter, or the `argo-chaos` / `litmus-admin` service accounts — those all
arrive with a subscriber manifest that ChaosCenter **generates per infrastructure**, carrying a server-side
infra id and access key. That cannot be committed, so `scripts/connect-chaos-infra.sh` (→ `make
connect-chaos-infra`) is a one-shot bootstrap rather than something Flux owns. Until it runs, nothing executes
chaos and `apps/common/litmus/rbac.yaml` binds to service accounts that do not exist yet.

Three traps, all of which look like something else:

- **`CHAOS_GRAPH_QL_ENDPOINT`** — the Go default is a hardcoded `http://chaos-litmus-server-service:9002`,
  i.e. it assumes the Helm release is named `chaos-litmus`. Ours is `litmus`, so `release.yaml` sets it
  explicitly. Without it the subscriber CrashLoopBackOffs on `Failed to confirm agent … no such host` while
  ChaosCenter still reports the infra registered. Mind the spelling: the field is `ChaosGraphQLEndpoint` with
  envconfig `split_words`, and envconfig splits the acronym — `CHAOS_GRAPHQL_ENDPOINT` is silently ignored.
- **The endpoint must be reachable from both sides.** It gets baked into the subscriber Deployment, so a
  `kubectl port-forward` address registers fine and then fails inside the cluster. Use the metallb IP.
- **`litmusctl` ignores `$KUBECONFIG`** and falls back to the current context in `~/.kube/config` — it will
  install the execution plane into the wrong cluster without saying so. Always pass `--kubeconfig`.

ChaosCenter 3.x also refuses *every* authenticated API call, including creating the first project, until the
initial `admin`/`litmus` password is rotated (`{"error":"default password not updated"}`).

The `appFlavour` workflow parameter (`weak` | `resilient` | `""`) picks which one; `""` uses a
pre-existing app. Experiments default to the containerd socket (`/var/run/containerd/containerd.sock`).

### Generated-from-directory ConfigMaps

Several ConfigMaps are checked in but produced from a directory by a make target — edit the source files,
then re-run the target and commit the result:

```sh
make create-dashboard-configmaps        # dashboards/sock-shop → infrastructure/lib/observability/configmap-dashboards-sock-shop.yaml
make create-litmus-server-rbac-configmaps  # apps/common/litmus/manifests → apps/common/litmus/configmap-manifests.yaml
make create-locust-configmap            # apps/common/loadtest/locustfile.py (prints to stdout)
```

Grafana picks dashboards up via the sidecar label — the dashboard target reminds you to add it manually.

### Proxy / custom CA support

Deliberate design point, not incidental. Proxy config has to be injected in several places: kind and most
tooling via `HTTPS_PROXY`/`HTTP_PROXY`/`NO_PROXY`; flux via the `clusters/local-proxy/flux-system`
kustomize patch; litmus via runtime `kubectl patch` (`make patch-litmus-ca-certs patch-litmus-proxy-env`,
patch files in `assets/`). **The litmus patch is now legacy** — the 3.x chart has a native top-level
`proxy.{httpProxy,httpsProxy,noProxy,components}` block, stubbed out in `apps/common/litmus/release.yaml`.
Custom CAs are overlaid into containers as a `ca-certs` ConfigMap generated from
the host's `/etc/ssl/certs/ca-certificates.crt` (`make create-ca-res` → `target/manifest-ca-certs.yaml`,
which is then fed to Terraform as `bootstrap_path`). Note the chicken-and-egg comment in
`clusters/local-proxy/flux-system/kustomization.yaml`: the proxy cannot be patched at bootstrap when the
initial repo fetch is over HTTPS.

### Access / ports

metallb shares one IP across services via `metallb.universe.tf/allow-shared-ip`. Litmus portal `9091`,
litmus server `9002`, Grafana `3000`, Zipkin `9411`, Kiali `20001`. Default creds: Grafana
`admin`/`prom-operator`, Litmus `admin`/`litmus`.

### Testing a change end to end

There is no CI job that actually reconciles this repo, and `flux bootstrap` needs a reachable git remote.
To exercise the real `GitRepository → Kustomization → HelmRelease` path without pushing anywhere public,
run a Gitea inside the test cluster and point Flux at it:

1. `kind create cluster --name ka0s --kubeconfig <scratch>/kubeconfig` with a ≥1.33 node image and the
   kubeadm patches from `tf/main.tf`. Use a **separate kubeconfig** — `kind create` otherwise rewrites the
   current context in `~/.kube/config`.
2. Deploy a minimal Gitea (sqlite, `INSTALL_LOCK=true`), then
   `su git -c "gitea admin user create ..."` — the CLI refuses to run as root — and create a repo via its API.
3. Copy the working tree (**not** a git clone, so uncommitted changes are covered) into a scratch dir,
   `git init`, commit, and push via `kubectl port-forward`.
4. In the *pushed copy only*, rewrite the `GitRepository` URL in `clusters/local/flux-system/gotk-sync.yaml`
   to the in-cluster Gitea service. Patching the live object is not enough — see the self-management note
   above; Flux will revert it to the GitHub URL and silently reconcile upstream `main` instead.
5. `kustomize build clusters/local/flux-system | kubectl apply --server-side -f -`, twice — the first pass
   installs the CRDs and the CRs in the same apply fail with "ensure CRDs are installed first".

Gotcha: the host may already be using port 3000 (Grafana's default), which produces confusing 404s from an
unrelated service rather than a connection error. Pick a free local port for the forward.

### `src/` (babashka/Clojure)

Exploratory `.cljc` for driving the Litmus Portal REST/GraphQL API (`ka0s.command`, `ka0s.config`). There is
no `bb.edn`/`deps.edn` and no build or test wiring — treat it as a scratch client, not a shipped component.
Raw `curl` equivalents live in `scratch.md`.

## CI

- `pr.yml` (PRs + push to main): `make fmt` and `make lint` only — Terraform gates.
- `test.yaml`: `./scripts/validate.sh`.
- `e2e.yaml`: kind + flux reconciliation, but still points at `./clusters/staging` and nginx/redis/podinfo
  HelmReleases that don't exist in this repo — it is stale/inherited from upstream.

`scripts/gh-disable-workflows.sh` disables `e2e` and `test`; the README suggests doing this on a fresh fork.

## Known rough edges in this repo

- README says `scripts/flux-bootstrap.sh`; the file is `scripts/flux-bootrap.sh`. README also references a
  `recreate-ca-res` target — the real ones are `create-ca-res` / `recreate-litmus-ca-res`.
- `infrastructure/lib/istio-helm-403/` and `istio-ingress-helm-403/` are raw-manifest workarounds for a 403
  from the Istio Helm repo; the live path is `lib/istio` + `lib/istio-ingress`.
- `postBuild.substitute` is intentionally left off the `apps` Kustomization to avoid fighting
  `kustomize.toolkit.fluxcd.io/substitute: disabled` in the knative operator manifests.
- `apps/production/` and `clusters/production/` are aspirational: the apps overlay is an empty placeholder
  and `clusters/production/infrastructure.yaml` points at `./infrastructure`, which has no root
  `kustomization.yaml`. Only the `local` cluster is real.
- `apps/production/podinfo-values.yaml` is a patch fragment, not a complete `HelmRelease`; it fails
  standalone kubeconform but is never built (its `patches:` entry is commented out).
- `faults/ka0s/` is an empty placeholder category — this repo serves a scenario, not its own faults.
- Experiments needing `/var/run/docker.sock` do not work on containerd (`disk-fill` is commented out of the
  sock-shop workflow for this reason).
- Open TODOs are tracked as `TODO` comments in-tree and in the README's TODO/Known Issues sections.
