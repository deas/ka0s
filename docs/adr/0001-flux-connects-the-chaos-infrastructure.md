# Flux connects the Chaos Infrastructure, not a human or OpenTofu

Status: accepted (2026-12-21), implemented (2026-12-22, sibling-alignment 10).

The Baseline includes a connected Chaos Infrastructure: a chaos environment
that cannot run an Experiment has not reached its Baseline. The Chaos
Infrastructure's subscriber manifest carries a server-issued id and access key,
so it cannot be committed. Instead, a Flux-managed, idempotent Job does the
connecting: it rotates the ChaosCenter `admin` password away from the default,
ensures a project, registers an infrastructure, applies the subscriber
manifest that ChaosCenter returns, and registers this repo as the ChaosHub
from the Git Server's Tracked Branch, so Experiments and manifests always come
from the same commit. It runs in its own `Kustomization` that
`dependsOn` `litmus`, and does nothing when already connected. The `admin`
password is generated in-cluster per cluster and kept in a Secret. It is not an
Out-of-git Input and never reaches git.

The registration remains server-side state. What becomes declarative is the act
of connecting, so a rebuild, a wiped ChaosCenter database or a deleted
subscriber is repaired on the next reconcile.

## Considered Options

- **A human runs `make connect-chaos-infra`** (the status quo): rejected, the
  Baseline must be reached "by itself".
- **OpenTofu connects after Flux brings ChaosCenter up**: rejected, tofu would
  wait on a Flux outcome, reversing the "tofu installs only what Flux cannot,
  then hands over" boundary the siblings share, and it heals nothing after
  cluster creation.
- **The admin password committed under SOPS**: rejected for now, it would make
  the SOPS key a required Out-of-git Input for a credential nothing outside the
  cluster needs.

## Consequences

- AGENTS.md's "The Litmus execution plane is not GitOps-managed" section and
  `docs/chaos-infrastructure.md` describe the old one-shot bootstrap and must
  change with the implementation.
- Humans read the generated password from the in-cluster Secret. `LITMUS_PASSWORD`
  stops being an input.
