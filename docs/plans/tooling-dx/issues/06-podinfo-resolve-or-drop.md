# Resolve or drop the dormant podinfo fragments

Status: done
Blocked by: none

`apps/apps/podinfo/` holds two fragments that were never deployed - see the
README in that directory. Either wire podinfo up as a real component with its own
`envs/*/apps.yaml` entry, or delete the directory.

Deliberately has no `kustomization.yaml` so `tools/validate.sh` stops trying to
kubeconform a patch fragment as a standalone resource.

## Comments

2026-12-22: `apps/apps/podinfo` (and the podinfo HelmRepository) deleted in sibling-alignment 03.
