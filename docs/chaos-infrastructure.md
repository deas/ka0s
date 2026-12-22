# Connecting a Chaos Infrastructure

LitmusChaos 3.x split what 2.x shipped as one thing into two:

- the **control plane**: ChaosCenter, deployed by Flux from `apps/apps/litmus`
- the **execution plane**: a *Chaos Infrastructure*, connected by a Flux-managed Job

The 2.x `SELF_AGENT` is gone, so **nothing executes chaos until an infrastructure is
connected**.

## Why a Job and not manifests

The Helm chart no longer ships the `ChaosEngine`/`ChaosExperiment`/`ChaosResult` CRDs,
the argo workflow controller, chaos-operator, chaos-exporter, or the `argo-chaos` /
`litmus-admin` service accounts. Those all arrive with a *subscriber manifest* that
ChaosCenter **generates per infrastructure**, carrying a server-side infra id and
access key. That manifest cannot be committed.

So Flux runs the act of connecting instead (ADR 0001): `apps/apps/litmus-connect`, a
Job in its own `litmus-connect` Kustomization after `litmus`. `ttlSecondsAfterFinished`
removes it a minute after it finishes, so every reconcile (every 5 minutes) runs it
again. Each run, in `connect.sh`:

1. generates the admin password into the `litmus-admin` Secret, once;
2. logs in with it, or with the default `litmus` and rotates that to it;
3. creates the `ka0s` environment;
4. unless an infrastructure named `ka0s` is active and the subscriber Deployment exists,
   deletes the stale ones, registers a new one and applies its subscriber manifest;
5. adds the `ka0s` ChaosHub, or points it at the Git Server's Tracked Branch.

A deleted subscriber, a wiped ChaosCenter database or a new cluster is repaired on the
next reconcile (`flux reconcile kustomization litmus-connect` once the Job is gone).
`make test` checks the result: the infrastructure is active and the hub lists every
Experiment in `experiments/`. `make litmus-login` prints the admin login.

## Traps, all of which look like something else

### `CHAOS_GRAPH_QL_ENDPOINT`

The Go default is a hardcoded `http://chaos-litmus-server-service:9002`, i.e. it
assumes the Helm release is named `chaos-litmus`. Ours is `litmus`, so
`apps/apps/litmus/release.yaml` sets it explicitly. It is also the address ChaosCenter
writes into the subscriber manifest (`SERVER_ADDR`).

Without it the subscriber CrashLoopBackOffs on `Failed to confirm agent … no such
host` **while ChaosCenter still reports the infra as registered**.

Mind the spelling. The Go field is `ChaosGraphQLEndpoint` with envconfig
`split_words`, and envconfig splits the acronym, so it is `CHAOS_GRAPH_QL_ENDPOINT`.
`CHAOS_GRAPHQL_ENDPOINT` is silently ignored.

### `registerInfra` needs a `Referer`

Without one it answers `unable to parse referer header`, and still stores a
half-registered infrastructure. The Job sends ChaosCenter's in-cluster URL.

### ChaosCenter refuses everything until the password is rotated

3.x rejects *every* authenticated API call, including creating the first project,
until the initial `admin`/`litmus` password is changed (`{"error":"default password not
updated"}`). The new one must be 8 to 16 characters with a digit, a lower and an upper
case letter and a special character. Rotating it creates the admin's `admin-project`.

### The API server's service proxy drops ChaosCenter's token

Through `.../services/http:litmus-frontend-service:9091/proxy`, login works but every
GraphQL call answers `invalid Token`. `make test` therefore asks ChaosCenter through the
Gateway's `litmus` listener (`make cluster-urls`).

## Related

- [chaoshub.md](./chaoshub.md): the hub layout ChaosCenter reads
- [litmus-api.md](./litmus-api.md): raw API notes
