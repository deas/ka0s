# 14 — Knative and Doom become Trials

Status: ready-for-agent
Blocked by: 03

Neither runs on a fresh clone, and the Baseline does not depend on them; each
is backed by a Trial Ticket. Knative's existing Tickets get `Type: Trial`;
Doom gets a new Trial Ticket. Turning one on is documented.

## Acceptance

- [ ] Fresh cluster: no Knative or Doom objects; `make test` passes
- [ ] Knative and Doom Tickets carry `Type: Trial`
- [ ] README's goal list and AGENTS.md mark both as Trials
