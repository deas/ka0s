# 13 — Recordings of the loops, like flux-conductr's

Status: done
Blocked by: none

Scripted sessions (`assets/*.sh`) recorded with asciinema and rendered to the
README's GIFs, ported from `flux-conductr`'s tooling-dx 08. ka0s has no Stages:
an Experiment run takes the promotion's place.

- [x] A cold bring-up, the Change loop and a refused push are recorded, and shown
      in the README with real time and speed.
- [x] They hold no secret and no path of this machine; the cluster ends back on
      the checkout's HEAD.
- [x] A run of the sock-shop Experiment is recorded (`make record-experiment`)
      and shown in the README.

## Comments

2026-12-29 — The first Experiment recording stopped early: with the siblings'
three kind clusters up, deploying sock-shop took the machine (16 CPUs, 43 GB, no
swap) to a load of 600, and the API server timed out. The run was removed.

2026-12-29 — Recorded with the siblings' clusters stopped: 13:02, load about 2,
22 GB available. pod-cpu-hog, pod-delete, pod-network-loss and pod-memory-hog
`Pass`, disk-fill `Fail`, as `weak` should.
