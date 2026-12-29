# 14 — Flux asks again for a dependency after 5 s, not 30

Status: done
Blocked by: none

A pushed change took 108 s to reach Locust (the first
`assets/change-loop.cast`, 2026-12-29): `loadtest` is four levels deep in `dependsOn`, and at each level
kustomize-controller waited for its default 30 s dependency retry.

## Acceptance

- [x] Both `FluxInstance`s pass `--requeue-dependency=5s` to
      kustomize-controller, and to no other controller.
- [x] Measured: the Change loop recorded again, the README's caption updated.

## Comments

2026-12-29 — `flux-conductr` gets the same patch, its tooling-dx 09 (branch
`feature-faster-dependency-retry`).

2026-12-29 — Measured on a cold cluster: 28 s instead of 108, about 10 of them
Locust adding a user a second. The siblings' clusters ran during the first
measurement and not during this one. The bring-up hardly changed: 11:06,
before 11:28; pulling images and starting pods dominate it.
