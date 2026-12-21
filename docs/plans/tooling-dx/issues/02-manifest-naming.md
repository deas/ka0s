# Settle manifest naming

Status: needs-triage
Blocked by: none

Naming inside component directories is inconsistent: `release.yaml` vs
`release-<name>.yaml` vs `manifest-<name>.yaml` vs bare `<name>.yaml`, and
`namespace.yaml` appears at several levels.

The `envs/` + `apps/infra` + `apps/apps` rename settled the *directory* names
against argocd-conductr; the file names inside them are still ad hoc.
