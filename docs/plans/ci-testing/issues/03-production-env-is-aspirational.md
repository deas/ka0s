# envs/production has never run

Status: needs-triage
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
