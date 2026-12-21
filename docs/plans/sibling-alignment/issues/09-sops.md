# 09 — SOPS, copied from flux-conductr

Status: ready-for-agent
Blocked by: 04

A secret can be committed, encrypted, exactly as in `flux-conductr`: the
same `.sops.yaml` rules, public keys tracked in `keys/`, `make gen-keys` and
`import-keys`, `decryption:` on every Flux Kustomization, a `sops-gpg` Secret
that is empty without the key. The Out-of-git Inputs are as in CONTEXT.md.

## Acceptance

- [ ] A test secret encrypted with `sops -e` is decrypted in-cluster, then removed again
- [ ] `make test` passes with and without the private key present
- [ ] secrets 01 is `done`; AGENTS.md has the secrets section
