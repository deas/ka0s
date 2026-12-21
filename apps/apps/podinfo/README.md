# podinfo (dormant)

Two leftover fragments, collected here during the `envs/` + `apps/infra` + `apps/apps`
rename so they stop hiding in per-cluster overlay tiers that no longer exist:

| File | Was | Why it is dormant |
| --- | --- | --- |
| `podinfo-github.yaml` | `apps/local/flux-system/podinfo-github.yaml` | Its overlay was commented out of `apps/local/kustomization.yaml`, so Flux never applied it. |
| `podinfo-values.yaml` | `apps/production/podinfo-values.yaml` | A **patch fragment**, not a complete `HelmRelease` — its `patches:` entry was commented out too. |

There is deliberately **no `kustomization.yaml`** here, which means:

- no `envs/*/apps.yaml` entry references this directory, and
- `tools/validate.sh` only YAML-parses these files instead of trying to
  `kubeconform` a patch fragment as if it were a whole resource. That last part
  used to be a standing false failure.

Either wire podinfo up properly or delete the directory — tracked in
`docs/plans/tooling-dx/`.
