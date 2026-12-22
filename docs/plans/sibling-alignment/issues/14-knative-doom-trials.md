# 14 — Knative and Doom become Trials

Status: ready-for-agent
Blocked by: 03

Both come up with every cold rebuild, and the Baseline does not depend on
them: no Core Component's Kustomization `dependsOn` theirs. Each is backed by
a Trial Ticket. Knative's existing Tickets get `Type: Trial`; Doom gets a new
Trial Ticket. Doom's HelmRelease is commented out today, so Doom either
deploys again or its Ticket says what it becomes instead.

## Acceptance

- [ ] Fresh cluster: Knative and Doom come up; no Core Kustomization depends on them; `make test` passes
- [ ] Knative and Doom Tickets carry `Type: Trial`
- [ ] README's goal list and AGENTS.md mark both as Trials

## Comments

2026-12-22 — rewritten before anyone claimed it: the user adopted
argocd-conductr's Trial definition (its commit 9651e4f), under which a Trial
comes up with every cold rebuild instead of being off on a fresh clone.
