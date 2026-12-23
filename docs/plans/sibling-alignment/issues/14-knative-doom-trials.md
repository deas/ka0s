# 14 — Knative and Doom become Trials

Status: done
Blocked by: 03

Both come up with every cold rebuild, and the Baseline does not depend on
them: no Core Component's Kustomization `dependsOn` theirs. Each is backed by
a Trial Ticket. Knative's existing Tickets get `Type: Trial`; Doom gets a new
Trial Ticket. Doom's HelmRelease is commented out today, so Doom either
deploys again or its Ticket says what it becomes instead.

## Acceptance

- [x] Fresh cluster: Knative and Doom come up; no Core Kustomization depends on them; `make test` passes
- [x] Knative and Doom Tickets carry `Type: Trial`
- [x] README's goal list and AGENTS.md mark both as Trials

## Comments

2026-12-22 — rewritten before anyone claimed it: the user adopted
argocd-conductr's Trial definition (its commit 9651e4f), under which a Trial
comes up with every cold rebuild instead of being off on a fresh clone.

**2026-12-23 — done.** Doom deploys again: `release-doom.yaml` is back in its
kustomization, pinned to deas's `doom` chart 0.1.2 (kubedoom 0.5.0), its
Kustomization after `infra-sources`. Its Trial Ticket is chaos-execution 04
(cluster-admin, every namespace a target, amd64 only); Knative's 01 and 02
carry `Type: Trial`. No Core Kustomization depends on `infra-knative`,
`knative-config` or `doom` (checked on the rendered env). README and AGENTS.md
mark both. On a cold rebuild (`make cluster-down cluster-up`) all three came
up Ready, and `make test` passed (the Baseline met in about 12 minutes).

2026-12-23 — Knative is no longer a Trial: a human removed it, as nothing used it: no Broker, Trigger, Source or Knative Service, Serving never enabled, and no Experiment touched it, for 11 pods and about 850 MiB on the node.
It went in two commits so the operator could finalize its `KnativeEventing`
first (`knative-config`, then `infra-knative`). Doom stays.
