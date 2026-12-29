# Backlog

Loose ends that are not Tickets yet, and the Tickets that wait on a human.
A human closes an item: deletes it, or turns it into a Ticket under
[`plans/`](./plans) and links it here until it is done. See
[`agents/issue-tracker.md`](./agents/issue-tracker.md).

## Waiting on a human

- [ ] sibling-alignment 20 (Tempo): waits on `argocd-conductr`'s observability 04
      to pin the Tempo and OpenTelemetry Collector chart versions.

- [ ] Astronomy Shop (sibling-alignment 21's Answer): make it the target, keep it
      beside sock-shop as a Trial, or drop it. It costs about 4 GiB on the node.
      Off the cluster until Tempo lands (20); decide once its traces show.

- [ ] observability 01 (replace the archived eventrouter) and 02 (loki and
      promtail on 2023 pins): wait on `argocd-conductr`'s observability 06,
      the siblings' logs pipeline (Alloy → Loki), so ka0s takes the same
      shipper and versions rather than changing alone.

- [ ] ci-testing 04 (Sync Rehearsal): proven on the cluster, not yet in CI.

- [ ] A pushed change takes up to about 100 s to reach a component deep in the
      `dependsOn` chain (measured on `loadtest`, 2026-12-29): each level waits
      for kustomize-controller's default 30 s dependency retry.
      `--requeue-dependency=5s`, a patch in the `FluxInstance`s, would cut it.
      Wanted here, and in `flux-conductr`?

- [ ] `pod-delete` passes on `weak` although every shopper request failed for
      about 20 s (`assets/experiment.cast`, 03:49 to 04:11): its probe asks
      `/catalogue` every 12 s with 3 retries, so it can miss the outage. Should
      the probe be stricter, or is that outage within the Steady State?

## Loose ends

From the sibling-alignment grilling (2026-12-21), see
[`plans/sibling-alignment`](./plans/sibling-alignment):

- [ ] An "Experiment as a promotion gate" (verified in test = the sock-shop
      Experiment held its Steady State) would belong beside `flux-conductr`'s
      promotion-gitops 05, not in ka0s, which has no Stages. Only if wanted there.
- [ ] Running the Baseline in CI waits on `flux-conductr`'s Ticket for it rather
      than being invented here.
