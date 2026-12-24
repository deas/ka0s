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

## Loose ends

From the sibling-alignment grilling (2026-12-21), see
[`plans/sibling-alignment`](./plans/sibling-alignment):

- [ ] An "Experiment as a promotion gate" (verified in test = the sock-shop
      Experiment held its Steady State) would belong beside `flux-conductr`'s
      promotion-gitops 05, not in ka0s, which has no Stages. Only if wanted there.
- [ ] Running the Baseline in CI waits on `flux-conductr`'s Ticket for it rather
      than being invented here.

From the main-only grilling (2026-12-24, sibling-alignment 22):

- [ ] `flux-conductr`'s unit check that README, AGENTS.md and `docs/*.md` name
      only `make` targets a Makefile documents with `##` (`test/doc_targets*.go`)
      is not ported. `docs/workflow.md` is where it would earn its keep.

Seen while writing `docs/workflow.md` (2026-12-24), where ka0s differs from
`flux-conductr` outside the branch model:

- [ ] `make cluster-down` leaves the `kind-ka0s` kube context behind;
      `flux-conductr`'s drops it (`tools/forget-kube-context`).
- [ ] `make lint` is `tflint` only; `flux-conductr`'s runs `go vet` too, and
      ka0s's `test/` has grown.
- [ ] `tf/` has no `generate-docs` target and no generated inputs table in its
      README (only the old `docker-generate-docs`); `flux-conductr` uses
      terraform-docs.
