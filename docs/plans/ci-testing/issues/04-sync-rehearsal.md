# 04 — Sync Rehearsal: apply the renders to a throwaway API server

Status: ready-for-human — built; proven on the cluster; CI remains
Blocked by: none

Both siblings replaced kubeconform with a Sync Rehearsal (`argocd-conductr`'s
sync-rehearsal Plan, `flux-conductr`'s ci-testing 04). Their reason holds here
too: kubeconform passes what the API server refuses, and
`-ignore-missing-schemas` let every custom resource through unchecked. Port
`flux-conductr`'s, at the same envtest and flux-operator versions.

## Acceptance

- [x] `make rehearsal` renders every Flux object from `envs/local` and
      `envs/local-proxy` and applies it to an envtest API server; passes.
- [x] `app-manifest/`, which the sock-shop Experiment applies, is rehearsed too.
- [x] An unknown field, a missing Namespace, an object without a namespace and
      a chart that does not render each fail, named.
- [x] The verdict is a pure function with unit tests.
- [x] `tools/rehearse-commit` gates `make gitea-push` and `make cluster-up`;
      `REHEARSAL=skip` overrides it, loudly.
- [x] kubeconform is gone; the test workflow runs the Rehearsal.
- [ ] CI passes on the change.
- [x] Proven on the cluster: a breaking commit is refused, the next good one is
      pushed and reaches the Baseline.

## Comments

2026-12-29 — Built. Differences from `flux-conductr`: two Envs (its
`local-proxy` has no Baseline, so this is its only check beyond rendering),
the Experiment's manifests, and no image automation or `ResourceSet`. No
runtime CRD is needed. About 36 s for both Envs. The refusals were tried with
bad commits in a scratch clone. SOPS-encrypted Secrets are not handled:
nothing enabled is encrypted.

2026-12-29 — Proven on a cluster brought up cold through the gate: a commit with
`replicas: "2"` on Locust was refused and Gitea's `main` did not move
(`assets/refused-push.cast`); a good one was pushed and `make test` passed
(`assets/change-loop.cast`).
