# Testing a change end to end, without a reachable remote

There is no CI job that actually reconciles this repo (see
`docs/plans/ci-testing/issues/02-stale-e2e-workflow.md`), and Flux needs a git remote it
can reach. sibling-alignment 06 replaces this procedure with a permanent in-cluster
Gitea. To exercise the real `GitRepository → Kustomization →
HelmRelease` path without pushing anywhere public, run a Gitea **inside** the test
cluster and point Flux at it.

## Why patching the live object is not enough

Flux reconciles `envs/local/flux-system/` like any other path (ADR 0002), so it
reapplies its own `FluxInstance` and, with it, the sync `GitRepository` URL from
`flux-instance.yaml` on every reconcile.

So `kubectl patch`ing that URL is pointless. It reverts within a minute and Flux
silently goes back to reconciling upstream. The URL has to change **in git**,
in the copy you push.

## Procedure

1. `kind create cluster --name ka0s --kubeconfig <scratch>/kubeconfig` with a ≥ 1.33
   node image and the kubeadm patches from `tf/main.tf`.

   Use a **separate kubeconfig** — `kind create` otherwise rewrites the current
   context in `~/.kube/config`.

2. Deploy a minimal Gitea (sqlite, `INSTALL_LOCK=true`), then
   `su git -c "gitea admin user create ..."` — the CLI refuses to run as root — and
   create a repo through its API.

3. Copy the **working tree** (not a `git clone`, so uncommitted changes are covered)
   into a scratch dir, `git init`, commit, and push via `kubectl port-forward`.

4. In the *pushed copy only*, rewrite `spec.sync.url` in
   `envs/local/flux-system/flux-instance.yaml` to the in-cluster Gitea service.

5. Install the Flux Operator, then apply that `FluxInstance`:

   ```sh
   helm install flux-operator oci://ghcr.io/controlplaneio-fluxcd/charts/flux-operator \
     --version 0.65.0 -n flux-system --create-namespace
   kubectl apply -f <pushed copy>/envs/local/flux-system/flux-instance.yaml
   ```

6. Watch it converge:

   ```sh
   flux get kustomizations --watch
   ```

   All the `infra-*` Kustomizations plus `litmus`, `monitoring`, `knative-config` and
   `doom` should reach Ready. Since the layout rename these are per-component, so a
   failure names the component instead of stalling everything behind one
   `infra-controllers`.

## Gotcha

The host may already be using port 3000 (Grafana's default), which produces
confusing 404s from an unrelated service rather than a connection error. Pick a free
local port for the forward.

## Related

The sibling argocd-conductr repo keeps a permanent in-cluster Gitea as a component
plus a scripted end-to-end pass (`tools/gitea-sync-demo.sh`). Doing the same here
would turn this procedure into a make target — tracked in `docs/plans/ci-testing/`.
