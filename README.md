# ka0s - Building Chaos around LitmusChaos on Kubernetes 🧪

The primary goal of this project is to build a Chaos Engineering environment around the [LitmusChaos](https://litmuschaos.io/) platform. We try hard to provide a smooth development process including GitOps based deployment. Hence, we are leveraging `flux`, `terraform`, `nix` (using [devenv as a nix flake](https://devenv.sh/guides/using-with-flakes/)) and `kind` (maybe `k3s` soon). `nix` is no requirement, but strongly recommended as it should automatically provide you with the other tools - you should not have to worry about how to install things with your package manager.

If you just want to kick the Chaos the tires quickly, or if you want to build a long lasting Chaos environment : This might be a place to start.

Experimentation is a natural element of Chaos Engineering. However, it should be just as natural in Software Development in general. That is why you might encounter bits (such as Knative) with no strong Chaos Engineering relationship in this repo. Those are meant to be optional.

The default `localhost` cluster environment has very few requirements. It should work on many types of clusters. However, it is optimized to work with just enough resources to run the whole Chaos Stack and the resilient Sock Shop. It aims to make things easiliy accessible.

Various things I built upon had minor issues (mostly because there where outdated). At this time, the "fixes" are here because I wanted to move on quickly. Would be happy to contribute back. 

This repo is derived from [flux-conductr](https://github.com/deas/flux-conductr). Look at that, if you are after a similar experience, focused on `flux` specifically.

## Features
- [LitmusChaos](https://litmuschaos.io/) platform
- This repo acts as a ChaosHub
- We serve the [Sock Shop Microservices Demo Application](https://microservices-demo.github.io/) as a scenario (defaulting to `containerd` experiments)
- Tightly integrated Prometheus Stack including Grafana provisioned for the Sock Shop Appliation
- Loki
- Istio Eventing/Serving/Tracing (zipkin)
- Cilium
- Knative
- [Locust](https://locust.io/) load testing (supporting the UI)
- Portal API usage examples
- Support for deployment in proxy/custom CA environments
- Flux-/Terraform Deployment
- Nix Dev Experience
- Doom (Opt-In/Next Gen)

## Bootrapping
Even though, we am trying to cover most things declaratively, some random bits may be covered by `make` targets. Simply calling the default target:

```sh
make
```
should output help hinting at what is covered.

You may also want to disable github actions to start.

Optional: Generate ssh deployent keys and add public key to your repo

```sh
make gen-keys
make gh-add-deploy-key
```

There is a `terraform` + `kind` based bootstrap in [`tf`](./tf).

```sh
cp sample.tfvars terraform.tfvars
# Set proper values in terraform.tfvars
make apply
```
This should spin up the limus server. Once it is up

```sh
make open-app
```

should open it in your browser.

Alternatively, you can bootstrap or even upgrade an existing cluster (be sure to have current kubecontext set properly). Also, make sure `flux --version` shows desired version.

```sh
./scripts/flux-bootstrap.sh
```

## Proxy / Custom CA support
We aim at supporting environments requiring a proxy (including custom CA certificate chains) to access external services.

A proxy has to be introduced in various places. Many systems (including  `kind`) support configuration via environment variables, namely `HTTPS_PROXY`, `HTTP_PROXY` and `NO_PROXY`.

For `flux`, we ship a [`local-proxy`](./clusters/local-proxy/flux-system/kustomization.yaml) cluster adding that environment. Set this cluster in `tf/terraform.tfvars` to try it.

For `litmus`, we only ship a runtime patch at the moment.

Regarding custom certificates, we simply overlay the compiled file in the containers using a `ConfigMap`. By default, we assume we can generate it on the host executing the initial deployment:

```sh
make -n recreate-ca-res
```

```sh
make -n patch-litmus-ca-certs patch-litmus-proxy-env
```

should give you an idea how we patch a system.

The `terraform` module provides a mechanism to patch the `coredns` `ConfigMap`. This may come in handy when working with a proxy.

I use `mitmproxy` locally to try things out.

## Misc
The `local` cluster uses metallb to provide a loadbalancer. It binds multiple services to a single IP using `metallb.universe.tf/allow-shared-ip`.

The following ports are used:
- `9091` : Litmus Portal
- `9002` : Litmus Server (for remote agents)
- `3000` : Grafana
- `9411` : Zipkin (Mesh/Tracing)
- `20001` : Kiali (Mesh/Istio)

Acting as a ChaosHub, this repo serves the `sock-shop` [scenario/experiment](./experiments/sock-shop/experiment.yaml). The hub follows the Litmus 3.x layout: predefined scenarios live in [`experiments/`](./experiments), chaos faults in [`faults/`](./faults).

### Autentication
Grafana : `admin` / `prom-operator`.
Litmus : `admin` / `litmus` - **but ChaosCenter 3.x refuses every API call until that initial password has been
rotated** (`{"error":"default password not updated"}`), including creating the first project. Change it in the UI, or:

```sh
curl -s -X POST "$LITMUS_ENDPOINT/auth/update/password" -H "Authorization: Bearer $TOKEN" \
  -d '{"username":"admin","oldPassword":"litmus","newPassword":"..."}'
```

### Connecting a Chaos Infrastructure

Litmus 3.x split the control plane (ChaosCenter, deployed by Flux) from the execution plane. The 2.x self-agent is
gone, so **nothing executes chaos until an infrastructure is connected** - that step is what installs the
`ChaosEngine`/`ChaosExperiment`/`ChaosResult` CRDs, the argo workflow controller, chaos-operator, chaos-exporter and
the `argo-chaos` / `litmus-admin` service accounts the scenarios reference.

ChaosCenter generates that manifest per infrastructure with a server-side id and access key, so it cannot be
committed and Flux cannot own it. Bootstrap it once with:

```sh
LITMUS_PASSWORD=... ./scripts/connect-chaos-infra.sh
```

`LITMUS_ENDPOINT` defaults to the metallb IP of `litmus-frontend-service`. It has to be reachable **both** from your
shell and from inside the cluster, because it is baked into the subscriber Deployment - a `kubectl port-forward`
address will not do.

## TODO
- There are TODO tags in the code
- Leverage `kustomize` with remote repos/resources in workflow (`litmuschaos/k8s:latest` does not yet have `git`) 
- Leverage Istio for failure injection?
- This repo can act as a ChaosHub - add it during setup
- Add first class support for `mitmproxy` (ship deployment)
- ~~Add first class support for remote agent?~~
- ~~Try GitOps scenarios?~~
- Manifests Naming
- Fix annoying terraform plan ` yaml_incluster`
- Add knative-serving/eventing/dns (using `nip.io`?)
- Add mongodb/prometheus convenience (e.g. auth) targets to `Makefile`
- ~~Test drive 3.0-beta~~ (now on 3.30.0)
- ~~Port the ChaosHub content to the 3.x `faults/` + `experiments/` layout~~
- Add ka0s-specific faults under `faults/ka0s/` (empty placeholder category for now)
- `experiments/sock-shop/experiment_cron.yaml` has drifted from `experiment.yaml` - it still uses `litmus-app-deployer` and lacks the `appFlavour`/`httpsProxy`/`socketPath` parameters
- ~~Bump Knative (operator still 1.8.6) and re-enable it~~ (now 1.21.4 and re-enabled)
- Move Knative to the 1.22.x operator - needs the kind node image on 1.34 first, see Known Issues
- Replace the archived `eventrouter` - currently disabled
- Bump `kube-prometheus-stack` (45.7.1), `loki` (4.8.0), `promtail` (6.9.3) and metallb (v0.13.7 in `tf/main.tf`) - all still on 2023 pins
- `infrastructure/base/istio/release-jaeger.yaml` is pinned at 0.69.1 and is not referenced by any kustomization - either wire it up on a current chart or drop it
- `disk-fill` does not yet play with containerd?
- Catchup `cron` scheduled sock-shop workflow
- Introduce PrometheusRule Sock-Shop alerts
- Recover chaos "enabled" in Sock Shop Dashboard
- ~~Introduce istio based tracing~~
- Introduce [deas/calendar_monkey](https://github.com/deas/calendar_monkey)? ;)
- Use NodePort instead of LoadBalancer locally (just like we do it in `flux-conductr`)


## Known Issues
- Some experiments from `litmus-go` appear to rely on `/var/run/docker.sock` which does not exist with containerd based environments ([see](https://docs.litmuschaos.io/docs/troubleshooting))
- The Knative operator is held at **1.21.4**, not the newest 1.22.x: 1.22 hard-fails at startup with `kubernetes version "1.33.12" is not compatible, need at least "1.34.0-0"`. Bump it together with `kind_cluster_image` in `tf/variables.tf`.
- `eventrouter` is currently **disabled**: `gcr.io/heptio-images/eventrouter` now answers 403 and the project is archived.
- Litmus 3.x is ChaosCenter (control plane) only. There is no `SELF_AGENT` any more, so no chaos executes until a Chaos Infrastructure is connected - see above.
- The chart's `CHAOS_GRAPH_QL_ENDPOINT` default assumes the release is named `chaos-litmus`; ours is `litmus`, so `apps/common/litmus/release.yaml` sets it explicitly. Without it every connected infrastructure CrashLoopBackOffs on `Failed to confirm agent ... no such host` while ChaosCenter still shows it registered. Note the odd spelling - envconfig splits the `GraphQL` acronym.
- `litmusctl` ignores `$KUBECONFIG`; it uses the current context in `~/.kube/config` unless `--kubeconfig` is passed. `scripts/connect-chaos-infra.sh` always passes it.
- Terraform builds cilium's values with a **shallow** `merge`, so the `hubble` block it injects replaces the repo's hubble config wholesale. The Terraform-installed cilium therefore runs with hubble at chart defaults until Flux adopts the release.
- Knative deployment straight from github deployment not possible
- ~~knative challenging, should probably merge `kustomize.toolkit.fluxcd.io/substitute: disabled` via `kustomize`~~ (done - see `infrastructure/lib/knative/kustomization.yaml`). Other things still need tweaks to upstream yaml to play with GitOps "... configured" / Managed fields
- Istio Ingress appears to have an image pulling issue, so it takes a while to come up
- litmus `helm` release removal should remove default agent?

## Misc/Random Bits
- https://docs.cilium.io/en/stable/network/istio/
- https://knative.dev/docs/install/installing-istio/#installing-istio
- Deploy knative straight from github? like flux-monitoring.yaml?
- [Running Knative with Istio in a Kind Cluster (old!)](https://www.arthurkoziel.com/running-knative-with-istio-in-kind/)
- [Install Knative using quickstart](https://knative.dev/docs/getting-started/quickstart-install/)

