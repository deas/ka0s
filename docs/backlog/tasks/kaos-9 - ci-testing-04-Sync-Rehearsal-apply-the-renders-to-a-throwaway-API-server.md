---
id: KAOS-9
title: 'ci-testing 04: Sync Rehearsal: apply the renders to a throwaway API server'
status: needs-human
assignee: []
created_date: '2027-01-01T12:32:15Z'
updated_date: '2027-01-01T12:32:19Z'
field_updated_at:
  content: '2027-01-01T12:32:19.258Z'
labels: []
milestone: m-2
dependencies: []
type: task
ordinal: 9000
workflow_history:
  - at: '2027-01-01T12:32:15Z'
    status: needs-human
  - at: '2027-01-01T12:32:19Z'
    checked: {ac: [1, 2, 3, 4, 5, 6, 8]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Both siblings replaced kubeconform with a Sync Rehearsal (`argocd-conductr`'s
sync-rehearsal Plan, `flux-conductr`'s ci-testing 04). Their reason holds here
too: kubeconform passes what the API server refuses, and
`-ignore-missing-schemas` let every custom resource through unchecked. Port
`flux-conductr`'s, at the same envtest and flux-operator versions.

Status before the conversion: ready-for-human — built; proven on the cluster; CI remains
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 `make rehearsal` renders every Flux object from `envs/local` and `envs/local-proxy` and applies it to an envtest API server; passes.
- [x] #2 `app-manifest/`, which the sock-shop Experiment applies, is rehearsed too.
- [x] #3 An unknown field, a missing Namespace, an object without a namespace and a chart that does not render each fail, named.
- [x] #4 The verdict is a pure function with unit tests.
- [x] #5 `tools/rehearse-commit` gates `make gitea-push` and `make cluster-up`; `REHEARSAL=skip` overrides it, loudly.
- [x] #6 kubeconform is gone; the test workflow runs the Rehearsal.
- [ ] #7 CI passes on the change.
- [x] #8 Proven on the cluster: a breaking commit is refused, the next good one is pushed and reaches the Baseline.
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:19Z

---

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

---
<!-- COMMENTS:END -->

## Questions & answers

<!-- SECTION:QUESTIONS:BEGIN -->
### Q1

Asked 2027-01-01T12:32:19Z by @claude

> The Sync Rehearsal is built and proven on the cluster; only the CI run is open (criterion 7). The `test` workflow that runs it is disabled on GitHub. Will you enable it there, under Actions? An agent then checks the next run and ticks the criterion. If it should stay off, say so, and the criterion is dropped.
<!-- SECTION:QUESTIONS:END -->
