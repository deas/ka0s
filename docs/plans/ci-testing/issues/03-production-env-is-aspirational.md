# envs/production has never run

Status: done
Blocked by: none

`envs/production/` is aspirational. Before the layout rename its
`infrastructure.yaml` pointed at `./infrastructure`, a directory with no root
`kustomization.yaml`, so the Kustomization could never reconcile at all; its
`apps.yaml` pointed at an empty placeholder overlay.

It now names real, env-independent component paths and its `apps.yaml` is a
commented stub - resolvable, still untested. Only `local` is exercised.

Deciding what production means here (a second kind cluster? a real one? promotion
between them, the way argocd-conductr uses Kargo and `stage/cluster-*` branches?)
is the actual open question.

## Comments

2026-12-22: `envs/production` deleted in sibling-alignment 03: ka0s is one cluster with no stages. Git history keeps it.
