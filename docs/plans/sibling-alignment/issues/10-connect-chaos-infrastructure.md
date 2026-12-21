# 10 — Flux connects the Chaos Infrastructure

Status: ready-for-agent
Blocked by: 06

No human step between `make cluster-up` and running an Experiment (ADR 0001).
A Flux-managed, idempotent Job generates the ChaosCenter admin password into an
in-cluster Secret, rotates `admin` to it, ensures a project, registers a
Chaos Infrastructure, applies its subscriber manifest and registers this repo
as the ChaosHub from the Git Server's Tracked Branch. It does nothing when
already connected. `make test` gains two assertions: the Chaos Infrastructure
is connected, and the ChaosHub lists this repo's Experiments.

## Acceptance

- [ ] Fresh `make cluster-up`, then `make test` passes including both new assertions
- [ ] Deleting the subscriber, then a reconcile, reconnects it
- [ ] `make connect-chaos-infra`, `tools/connect-chaos-infra.sh` (and with it the last need for `litmusctl`) and `LITMUS_PASSWORD` are gone; a make target prints the generated password
- [ ] chaos-hub 01 is `done`; `docs/chaos-infrastructure.md` and AGENTS.md describe the Job
