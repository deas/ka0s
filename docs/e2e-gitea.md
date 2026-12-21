# Testing a change end to end, without a reachable remote

There is no CI job that actually reconciles this repo (see
`docs/plans/ci-testing/issues/02-stale-e2e-workflow.md`), and `flux bootstrap` needs a git
remote it can reach. To exercise the real `GitRepository → Kustomization →
HelmRelease` path without pushing anywhere public, run a Gitea **inside** the test
cluster and point Flux at it.

## Why patching the live object is not enough

`envs/local/` has **no** `kustomization.yaml`, so Flux auto-generates one from every
`.yaml` below it — including `flux-system/gotk-*.yaml`. That is what makes Flux
self-managing: it reapplies its own components and, critically, the `GitRepository`
URL from `gotk-sync.yaml` on every reconcile.

So `kubectl patch`ing that URL is pointless. It reverts within a minute and Flux
silently goes back to reconciling upstream `main`. The URL has to change **in git**,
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

4. In the *pushed copy only*, rewrite the `GitRepository` URL in
   `envs/local/flux-system/gotk-sync.yaml` to the in-cluster Gitea service.

5. Apply the bootstrap:

   ```sh
   kustomize build envs/local/flux-system | kubectl apply --server-side -f -
   ```

   **Twice.** The first pass installs the CRDs, and the CRs in the same apply fail
   with "ensure CRDs are installed first".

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
