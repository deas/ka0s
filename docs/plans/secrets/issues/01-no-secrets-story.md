# There is no secrets story

Status: done
Blocked by: none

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

## Comments

2026-12-23 — done by sibling-alignment 09: SOPS with GPG, as flux-conductr.
