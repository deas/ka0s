# Backlog

Loose ends that are not Tickets yet, and the Tickets that wait on a human.
A human closes an item: deletes it, or turns it into a Ticket under
[`plans/`](./plans) and links it here until it is done. See
[`agents/issue-tracker.md`](./agents/issue-tracker.md).

## Waiting on a human

- [ ] sibling-alignment 20 (Tempo): waits on `argocd-conductr`'s observability 04
      to pin the Tempo and OpenTelemetry Collector chart versions.

## Loose ends

From the sibling-alignment grilling (2026-12-21), see
[`plans/sibling-alignment`](./plans/sibling-alignment):

- [ ] An "Experiment as a promotion gate" (verified in test = the sock-shop
      Experiment held its Steady State) would belong beside `flux-conductr`'s
      promotion-gitops 05, not in ka0s, which has no Stages. Only if wanted there.
- [ ] Running the Baseline in CI waits on `flux-conductr`'s Ticket for it rather
      than being invented here.
