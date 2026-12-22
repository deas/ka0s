# Connecting a Chaos Infrastructure

LitmusChaos 3.x split what 2.x shipped as one thing into two:

- the **control plane** — ChaosCenter, deployed by Flux from `apps/apps/litmus`
- the **execution plane** — a *Chaos Infrastructure*, which is **not** GitOps-managed

The 2.x `SELF_AGENT` is gone, so **nothing executes chaos until an infrastructure is
connected**. Until then, `apps/apps/litmus/rbac.yaml` binds to service accounts that
do not exist.

## Why Flux cannot own this

The Helm chart no longer ships the `ChaosEngine`/`ChaosExperiment`/`ChaosResult` CRDs,
the argo workflow controller, chaos-operator, chaos-exporter, or the `argo-chaos` /
`litmus-admin` service accounts. Those all arrive with a *subscriber manifest* that
ChaosCenter **generates per infrastructure**, carrying a server-side infra id and
access key.

That manifest cannot be committed, which is why this is a one-shot bootstrap script
rather than something Flux reconciles:

```sh
LITMUS_PASSWORD=... make connect-chaos-infra     # -> tools/connect-chaos-infra.sh
```

`LITMUS_ENDPOINT` defaults to the LoadBalancer IP (from cloud-provider-kind) of `litmus-frontend-service`.

## Three traps, all of which look like something else

### `CHAOS_GRAPH_QL_ENDPOINT`

The Go default is a hardcoded `http://chaos-litmus-server-service:9002` — i.e. it
assumes the Helm release is named `chaos-litmus`. Ours is `litmus`, so
`apps/apps/litmus/release.yaml` sets it explicitly.

Without it the subscriber CrashLoopBackOffs on `Failed to confirm agent … no such
host` **while ChaosCenter still reports the infra as registered**.

Mind the spelling. The Go field is `ChaosGraphQLEndpoint` with envconfig
`split_words`, and envconfig splits the acronym — so it is `CHAOS_GRAPH_QL_ENDPOINT`.
`CHAOS_GRAPHQL_ENDPOINT` is silently ignored.

### The endpoint must be reachable from both sides

It gets baked into the subscriber Deployment. So a `kubectl port-forward` address
registers fine from your shell and then fails from inside the cluster. Use the
LoadBalancer IP.

### `litmusctl` ignores `$KUBECONFIG`

It falls back to the current context in `~/.kube/config` and will install the
execution plane into the wrong cluster without saying so. Always pass
`--kubeconfig` — `tools/connect-chaos-infra.sh` does.

## ChaosCenter refuses everything until the password is rotated

3.x rejects *every* authenticated API call, including creating the first project,
until the initial `admin`/`litmus` password is changed:

```json
{"error":"default password not updated"}
```

Change it in the UI, or:

```sh
curl -s -X POST "$LITMUS_ENDPOINT/auth/update/password" -H "Authorization: Bearer $TOKEN" \
  -d '{"username":"admin","oldPassword":"litmus","newPassword":"..."}'
```

## Related

- [chaoshub.md](./chaoshub.md) — the hub layout ChaosCenter reads
- `make apply-litmus-crds` — applies the portal CRDs only, which `litmusctl` needs
  before it can deploy
- `docs/plans/chaos-hub/` — open work on the hub side
