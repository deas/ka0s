# 10 — Flux connects the Chaos Infrastructure

Status: done
Blocked by: 06

No human step between `make cluster-up` and running an Experiment (ADR 0001).
A Flux-managed, idempotent Job generates the ChaosCenter admin password into an
in-cluster Secret, rotates `admin` to it, ensures a project, registers a
Chaos Infrastructure, applies its subscriber manifest and registers this repo
as the ChaosHub from the Git Server's Tracked Branch. It does nothing when
already connected. `make test` gains two assertions: the Chaos Infrastructure
is connected, and the ChaosHub lists this repo's Experiments.

## Acceptance

- [x] Fresh `make cluster-up`, then `make test` passes including both new assertions
- [x] Deleting the subscriber, then a reconcile, reconnects it
- [x] `make connect-chaos-infra`, `tools/connect-chaos-infra.sh` (and with it the last need for `litmusctl`) and `LITMUS_PASSWORD` are gone; a make target prints the generated password
- [x] chaos-hub 01 is `done`; `docs/chaos-infrastructure.md` and AGENTS.md describe the Job

## Comments

2026-12-22 — done (`b5d8822`, `8ce1040`, with `6524b27`).

- Fresh `make cluster-up` (Gitea): `litmus-connect` Ready, subscriber,
  chaos-operator and workflow-controller running. `make test` run 21 minutes
  after bring-up: 29 of 29 specs, including the Chaos Infrastructure and
  ChaosHub assertions.
- Deleting `deploy/subscriber`, then `flux reconcile kustomization
  litmus-connect` once the TTL'd Job was gone: the Job deleted the stale
  infrastructures, registered a new one, and the subscriber came back.
- The admin password goes to the `litmus-admin` Secret; `make litmus-login`
  prints it. `make connect-chaos-infra`, `tools/connect-chaos-infra.sh`,
  `apply-litmus-crds` and `LITMUS_PASSWORD` are gone; nothing needs litmusctl.
- Found on the way (`6524b27`): `KubeProxyDown` and
  `etcdDatabaseHighFragmentationRatio` fire about 15 minutes after bring-up,
  so every earlier green `make test` passed only by running sooner.
  kube-proxy monitoring is off as in flux-conductr; the etcd rule is
  disabled until the kube-prometheus-stack upgrade (19), which has to remove
  that line again.
- The check asks ChaosCenter at its LoadBalancer IP: the API server's service
  proxy drops the token, so GraphQL answers `invalid Token` through it.
- `registerInfra` needs a `Referer` header, and without one it still stores a
  half-registered infrastructure; the Job sends ChaosCenter's in-cluster URL.
