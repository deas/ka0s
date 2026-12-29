<a id="readme-top"></a>

# ka0s - Building Chaos around LitmusChaos on Kubernetes 🧪

<!-- ABOUT THE PROJECT -->

## About The Project

The primary goal of this project is to build a Chaos Engineering environment around the
[LitmusChaos](https://litmuschaos.io/) platform. We try hard to provide a smooth
development process including GitOps based deployment. Hence, we are leveraging `flux`,
`opentofu`, `kind` and [`mise`](https://mise.jdx.dev/), which installs every other tool
at its pinned version - you should not have to worry about how to install things with
your package manager.

If you just want to kick the Chaos tires quickly, or if you want to build a long lasting
Chaos environment: This might be a place to start.

Experimentation is a natural element of Chaos Engineering. However, it should be just as
natural in Software Development in general. That is why you might encounter bits with no
strong Chaos Engineering relationship in this repo. Those are meant to
be optional.

This repo is derived from [flux-conductr](https://github.com/deas/flux-conductr). Its
layout, cluster lifecycle, documentation and task-management conventions are shared with
the sibling [argocd-conductr](https://github.com/deas/argocd-conductr) - the same idea on
Argo CD instead of Flux.

### Goals

Speed and security come first; stability follows from them
([guiding principles](./AGENTS.md#guiding-principles)).

- A Chaos Engineering environment you can rebuild from scratch, fast
- The default `local` env has very few requirements and is optimized to run the whole
  Chaos stack plus the resilient Sock Shop on just enough resources
- Everything accessible: one Gateway, a listener per UI, `make cluster-urls` prints them, no port-forward archaeology
- Declarative by default - edit manifests, commit, let Flux reconcile
- First-class support for proxy / custom-CA environments
- Act as a ChaosHub, not just consume one

### Non Goals

- Multi-cluster and stage promotion. The sibling argocd-conductr covers that ground
  (Kargo, `stage/cluster-*` branches); ka0s is one cluster with no stages.
- Being a general-purpose platform repo. Components with no chaos relationship are
  opt-in, and some are dormant.

### Decisions

Various things we built upon had minor issues, mostly because they were outdated. For
now the "fixes" live here because we wanted to move on quickly - happy to contribute
back.

**OpenTofu installs the bare minimum, Flux does the rest.** `tf/` creates the kind
cluster and installs only what Flux cannot install itself: the CNI (there is no network
yet) and Flux. Cilium's version and values are *parsed out of* the Flux
`HelmRelease` so that manifest stays the single source of truth rather than being
duplicated in HCL.

**One Flux `Kustomization` per component.** `envs/<env>/` holds bootstrap manifests
only; ordering is expressed with `dependsOn` per component rather than two coarse
"controllers then configs" phases. A single unhealthy component then holds only itself
non-ready instead of the whole platform.

**Flux connects the execution plane** (ADR 0001). Litmus 3.x generates the Chaos
Infrastructure subscriber manifest per infrastructure with a server-side id and access
key, so it cannot be committed. A Flux-managed Job (`apps/apps/litmus-connect`)
connects it instead, and registers this repo as the ChaosHub, on every reconcile.

**The ChaosHub contract is directory names.** `experiments/` and `faults/` are read by
name, with no manifest declaring the hub - so a wrong name reports zero faults instead
of failing loudly. Do not restructure them casually.

### Features

- [LitmusChaos](https://litmuschaos.io/) platform
- This repo acts as a ChaosHub
- We serve the [Sock Shop Microservices Demo Application](https://microservices-demo.github.io/)
  as a scenario (defaulting to `containerd` experiments)
- Tightly integrated Prometheus Stack including Grafana provisioned for the Sock Shop
  application
- Loki
- Istio and Kiali, tracing (zipkin)
- Cilium
- [Locust](https://locust.io/) load, always on: it browses sock-shop through the Gateway, its UI is a listener
- Portal API usage examples
- Support for deployment in proxy/custom CA environments
- Flux + OpenTofu deployment
- `mise` for uniform tool versions locally and in CI
- `make` based tasks, one front door
- Doom, kubedoom (a Trial)

<p align="right">(<a href="#readme-top">back to top</a>)</p>

<!-- GETTING STARTED -->

## Getting Started

### Prerequisites

- `make`
- `docker` (for `kind`), with a rootful daemon
- `mise` - installs everything else pinned in `.tool-versions` (`opentofu`, `flux2`,
  `kubectl`, `helm`, `istioctl`, `sops`, `gh`, `go`, ...)

```sh
make install-tools     # mise install
```

### Usage

The root [`Makefile`](./Makefile) is the entrypoint. Run `make` for the full list of
targets; the **Clusters** section brings everything up from scratch (kind → cilium →
Flux, plus cloud-provider-kind on the host) via the OpenTofu module in [`./tf`](./tf), which it drives for you:

```sh
make cluster-up            # the usual entrypoint (ENV=local, GIT_SERVER=gitea)
make gitea-push            # after a commit: rehearse it, push it to the in-cluster Gitea, Flux syncs at once
make cluster-proxy-up      # the proxy / custom-CA variant (ENV=local-proxy)
make cluster-urls          # every UI behind the Gateway, with its login
make open-app              # open the Litmus portal through the Gateway
make test                  # the Baseline check: every Flux object Ready, only Watchdog firing
make cluster-down          # tear the current ENV cluster back down
```

`cluster-up` picks the right `tofu` workspace and tfvars per env, so you never touch
`tofu workspace` directly. `tf/` is the engine - `make -C tf apply` still works if you
prefer to drive it yourself. Override the env on any target:

```sh
make cluster-up ENV=local-proxy
```

Flux reads the in-cluster Gitea by default, so a **committed** change reaches the
cluster with `make gitea-push`, whatever branch is checked out, and never needs
GitHub. It first runs the **Sync Rehearsal**: it renders what Flux would deploy,
applies it to a throwaway API server and refuses a commit that would not sync
(`make rehearsal` runs it alone, without a cluster). `main` is the only long-lived branch: `git push origin main`, after `make test`
passed, is the Release, and `make cluster-up GIT_SERVER=github` runs that, not your
checkout. The loops are in [`docs/workflow.md`](./docs/workflow.md).

<details>
<summary>Recording: from nothing to the Baseline in 11½ minutes</summary>

`make cluster-up`, Flux's objects settling, `make test`. Played at 12×, on a
machine that ran three other kind clusters. The output of `make cluster-up` is cut
to its progress lines.

![A cold bring-up: the cluster is created, Flux deploys everything, the Baseline holds](./assets/bring-up.gif)

</details>

<details open>
<summary>Recording: a change, from the edit to the Baseline in 3 minutes</summary>

Locust's users: edit, commit, `make gitea-push`, `make test`. Played at 3×. The
cluster follows 108 seconds after the push, most of it Flux waiting for the
Kustomizations that `loadtest` depends on. The output of `make gitea-push` is
cut to its progress lines.

![The Change loop: edit, commit, push, the cluster follows, the Baseline holds](./assets/change-loop.gif)

</details>

<details>
<summary>Recording: a commit that would not sync never leaves the checkout</summary>

`replicas: "2"`, a quoted number: kustomize accepts it, the Sync Rehearsal does
not, and names the Flux object, the manifest and the field. Played at 2×: 67
seconds in real time. The output of `make gitea-push` is cut to its progress
lines and the report.

![A refused push: the Sync Rehearsal names the bad field, the cluster is untouched](./assets/refused-push.gif)

</details>

If you want to see what a target will do before running it, dry-run it first:

```sh
make -n cluster-up
```

Note `make -n` is not fully side-effect-free for the `cluster-*` targets: make executes
recipe lines containing `$(MAKE)`, so it really does select or create the tofu workspace.

Once `make test` passes, the Chaos Infrastructure is connected and ChaosCenter lists
this repo's Experiments: open it with `make open-app` and log in with what
`make litmus-login` prints.

`make run-experiment` starts the sock-shop Experiment without the portal.

<details open>
<summary>Recording: five Faults against the weak sock-shop in 13 minutes</summary>

The Experiment deploys the shop with one replica of everything, injects one Fault
after another while Locust shops, and removes it again. The probes judge each
Fault: only `disk-fill` fails, since nothing takes over from the one catalogue
database. Played at 14×.

![The sock-shop Experiment: four Faults pass, disk-fill fails, with the load beside them](./assets/experiment.gif)

</details>

See [docs/chaos-infrastructure.md](./docs/chaos-infrastructure.md) - there are three
traps there that each look like something else.

### Proxy / Custom CA support

We aim at supporting environments requiring a proxy (including custom CA certificate
chains) to access external services. A proxy has to be introduced in various places.
Many systems (including `kind`) support configuration via environment variables, namely
`HTTPS_PROXY`, `HTTP_PROXY` and `NO_PROXY`.

For `flux`, we ship a
[`local-proxy`](./envs/local-proxy/flux-system/flux-instance.yaml) env adding that
environment - `make cluster-proxy-up` brings it up.

For `litmus`, the `local-proxy` env sets the chart's own
`proxy.{httpProxy,httpsProxy,noProxy,components}` block and CA mount, as a patch on the
`litmus` HelmRelease in [`envs/local-proxy/apps.yaml`](./envs/local-proxy/apps.yaml).
The env has no Baseline yet: `make test` needs a proxy to run against (networking 02).

Regarding custom certificates, we simply overlay the compiled file in the containers
using a `ConfigMap`. By default, we assume we can generate it on the host executing the
initial deployment:

```sh
make -n create-ca-res
make -n recreate-litmus-ca-res
```

should give you an idea how we patch a system. The OpenTofu module also provides a
mechanism to patch the `coredns` `ConfigMap`, which comes in handy behind a proxy. I use
`mitmproxy` locally to try things out.

### Access

Every UI is one listener of the cluster's single `Gateway` (`apps/infra/gateway`), as in
the siblings, but served by Istio rather than Envoy Gateway
([ADR 0003](./docs/adr/0003-keep-istio-and-kiali.md)): edge traffic to the meshed target
stays in the mesh and shows in Kiali. The Gateway's proxy gets an IP on the kind network
from [cloud-provider-kind](https://github.com/kubernetes-sigs/cloud-provider-kind), a
helper on the host that `make cluster-up` starts (one instance serves every kind cluster,
the siblings' too). No host names or DNS: `http://<that IP>:<port>`.

| Listener | Port | UI | Login |
| --- | --- | --- | --- |
| `litmus` | `9091` | Litmus Portal (ChaosCenter) | `admin` and a password generated per cluster |
| `grafana` | `3000` | Grafana | from the `prometheus-grafana` Secret |
| `kiali` | `20001` | Kiali (the mesh) | a token: `kubectl -n istio-system create token kiali` |
| `hubble-ui` | `8080` | Hubble UI (Cilium flows) | none |
| `zipkin` | `9411` | Zipkin (tracing; Tempo replaces it) | none |
| `gitea` | `3030` | Gitea, the in-cluster Git Server | the `gitea_admin` user `tools/gitea login` prints |
| `locust` | `8089` | Locust, the load on sock-shop | none |
| `sock-shop` | `8079` | The Experiment's target, while a run has it deployed | none |

`make cluster-urls` prints each listener's URL with its login, read from the cluster.
`make open-app` opens the portal; `make litmus-login` prints its login (the connect Job
rotates the default `litmus` away; see
[docs/chaos-infrastructure.md](./docs/chaos-infrastructure.md)).

<p align="right">(<a href="#readme-top">back to top</a>)</p>

<!-- DOCUMENTATION -->

## Documentation

| Doc | What is in it |
| --- | --- |
| [AGENTS.md](./AGENTS.md) | The full map: layout, bootstrap flow, ordering, rough edges. Canonical for humans and agents alike. |
| [docs/workflow.md](./docs/workflow.md) | The loops: static checks, bring up, change, release, tear down |
| [docs/chaos-infrastructure.md](./docs/chaos-infrastructure.md) | Connecting the Litmus 3.x execution plane, and the three traps around it |
| [docs/chaoshub.md](./docs/chaoshub.md) | The ChaosHub directory contract and the 2.x → 3.x rename |
| [docs/litmus-api.md](./docs/litmus-api.md) | Raw `curl` against the Portal REST/GraphQL API |
| [docs/agents/](./docs/agents/) | Issue tracker, triage labels and domain-doc conventions |

<p align="right">(<a href="#readme-top">back to top</a>)</p>

<!-- TODO -->

## TODO

Tracked work lives in [`docs/plans/`](./docs/plans) as markdown, one Ticket per file, with
the Backlog in [`docs/TODO.md`](./docs/TODO.md) - no external tracker. See [docs/agents/issue-tracker.md](./docs/agents/issue-tracker.md) for
the conventions.

Themes: [`chaos-hub`](./docs/plans/chaos-hub),
[`chaos-execution`](./docs/plans/chaos-execution), [`sock-shop`](./docs/plans/sock-shop),
[`observability`](./docs/plans/observability),
[`networking`](./docs/plans/networking), [`tooling-dx`](./docs/plans/tooling-dx),
[`ci-testing`](./docs/plans/ci-testing), [`secrets`](./docs/plans/secrets),
[`sibling-alignment`](./docs/plans/sibling-alignment).

There are also `TODO` tags in the code - they carry context.

<p align="right">(<a href="#readme-top">back to top</a>)</p>

<!-- KNOWN ISSUES -->

## Known Issues

- `eventrouter` is currently **disabled**: `gcr.io/heptio-images/eventrouter` now answers
  403 and the project is archived.
- Litmus 3.x is ChaosCenter (control plane) only. There is no `SELF_AGENT` any more, so
  no chaos executes until a Chaos Infrastructure is connected - see above.
- The chart's `CHAOS_GRAPH_QL_ENDPOINT` default assumes the release is named
  `chaos-litmus`; ours is `litmus`, so `apps/apps/litmus/release.yaml` sets it
  explicitly. Without it every connected infrastructure CrashLoopBackOffs on
  `Failed to confirm agent ... no such host` while ChaosCenter still shows it
  registered. Note the odd spelling - envconfig splits the `GraphQL` acronym.
- OpenTofu builds cilium's values with a **shallow** `merge`, so the `hubble` block it
  injects replaces the repo's hubble config wholesale. The OpenTofu-installed cilium
  therefore runs with hubble at chart defaults until Flux adopts the release.
- `tf/` declares **two** kubectl providers (`gavinbunney` and `alekc`) because the
  upstream `deas/terraform-modules`, pinned at `?ref=main`, disagrees with itself. See
  `docs/plans/tooling-dx/issues/05-collapse-kubectl-providers.md`.
- ~~Istio Ingress appears to have an image pulling issue, so it takes a while to come up.~~
  It was not the images, and it never came up. `kube_proxy_mode = "none"` plus cilium's
  default `kubeProxyReplacement: false` meant nothing implemented Services for
  host-network traffic, so the apiserver could not reach the `istiod` sidecar-injector
  webhook and the `istio-ingress` ReplicaSet sat at 0 replicas retrying `FailedCreate`.
  Fixed by enabling `kubeProxyReplacement` in `apps/infra/cilium/release-cilium.yaml`.
- litmus `helm` release removal should remove the default agent?

<p align="right">(<a href="#readme-top">back to top</a>)</p>

<!-- REFERENCES -->

## References

- [flux2-kustomize-helm-example](https://github.com/fluxcd/flux2-kustomize-helm-example) - the layout ancestor
- [Ways of structuring your repositories](https://fluxcd.io/flux/guides/repository-structure/)
- [LitmusChaos docs](https://docs.litmuschaos.io/)
- https://docs.cilium.io/en/stable/network/istio/

<p align="right">(<a href="#readme-top">back to top</a>)</p>
