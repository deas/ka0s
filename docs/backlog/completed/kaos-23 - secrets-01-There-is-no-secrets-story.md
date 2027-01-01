---
id: KAOS-23
title: 'secrets 01: There is no secrets story'
status: done
assignee: []
created_date: '2027-01-01T12:32:16Z'
updated_date: '2027-01-01T12:32:20Z'
field_updated_at:
  content: '2027-01-01T12:32:20.206Z'
labels: []
milestone: m-6
dependencies: []
type: task
ordinal: 23000
workflow_history:
  - at: '2027-01-01T12:32:16Z'
    status: done
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
ka0s has no way to commit a secret. `apps/apps/flux-system/secret-regcred.yaml`
exists but is not referenced by any kustomization, and the `decryption:` /
`sops-gpg` blocks in `envs/*/infrastructure.yaml` are commented out. `tf/` can
inject an out-of-band `sops-gpg` key via `var.additional_keys`, but nothing
consumes it.

argocd-conductr prefers **Sealed Secrets** (`kubeseal`, cert at
`assets/kubeseal.pem`) with **SOPS** + age/GPG as the alternative
(`.sops.yaml`, `tools/gen-keys.sh`), and never commits plaintext.

Flux makes the SOPS half easy - `Kustomization.spec.decryption` is native, no
kustomize-sops plugin needed - so wiring it up is mostly a decision, not work.
<!-- SECTION:DESCRIPTION:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:20Z

---

2026-12-23 — done by sibling-alignment 09: SOPS with GPG, as flux-conductr.

---
<!-- COMMENTS:END -->
