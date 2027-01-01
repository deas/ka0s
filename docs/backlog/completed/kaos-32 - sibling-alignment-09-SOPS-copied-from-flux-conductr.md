---
id: KAOS-32
title: 'sibling-alignment 09: SOPS, copied from flux-conductr'
status: done
assignee: []
created_date: '2027-01-01T12:32:17Z'
updated_date: '2027-01-01T12:32:21Z'
field_updated_at:
  content: '2027-01-01T12:32:21.141Z'
labels: []
milestone: m-7
dependencies:
  - KAOS-27
documentation:
  - docs/plans/sibling-alignment/spec.md
type: task
ordinal: 32000
workflow_history:
  - at: '2027-01-01T12:32:17Z'
    status: done
  - at: '2027-01-01T12:32:21Z'
    checked: {ac: [1, 2, 3]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
A secret can be committed, encrypted, exactly as in `flux-conductr`: the
same `.sops.yaml` rules, public keys tracked in `keys/`, `make gen-keys` and
`import-keys`, `decryption:` on every Flux Kustomization, a `sops-gpg` Secret
that is empty without the key. The Out-of-git Inputs are as in CONTEXT.md.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 A test secret encrypted with `sops -e` is decrypted in-cluster, then removed again
- [x] #2 `make test` passes with and without the private key present
- [x] #3 secrets 01 is `done`; AGENTS.md has the secrets section
<!-- AC:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:21Z

---

**2026-12-23 — done.** As flux-conductr: `.sops.yaml` (ka0s's own key,
`98ADF6C1…CD3B`), `keys/` with the public halves tracked, `make gen-keys` and
`import-keys`, `decryption:` on every Kustomization through a patch in
`envs/{local,local-proxy}/kustomization.yaml`, and OpenTofu's `sops-gpg`
Secret, empty without `keys/ka0s-priv.asc`. `validate.sh` skips Secrets, as
there. One deviation: `gen-keys.sh` adds `%no-protection`, since a batch key
otherwise asks for a passphrase that Flux could not use.

Verified on the live cluster (its `sops-gpg` Secret created by hand and
`tofu import`ed, since a targeted apply would also have upgraded cilium): a
Secret encrypted with `sops -e` in `apps/infra/sources` came out as
`decrypted-by-flux`, then went again and was pruned. `make test` passed with
the key; with the Secret's data removed, as OpenTofu makes it without the key,
the Kustomizations reconciled and `make test` passed again. Then the key went back.

---
<!-- COMMENTS:END -->
