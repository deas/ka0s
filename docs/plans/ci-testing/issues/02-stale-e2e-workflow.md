# e2e.yaml is stale/inherited from upstream

Status: done
Blocked by: none

`.github/workflows/e2e.yaml` is inherited from `flux2-kustomize-helm-example` and
does not describe this repo: it referenced `./clusters/staging` (repointed at
`./envs/local` during the layout rename purely so it stops naming a path that does
not exist) and reconciles nginx/redis/podinfo HelmReleases that are not here.

`tools/gh-disable-workflows.sh` disables `e2e` and `test`, and the README suggests
doing that on a fresh fork - which tells you how much this is trusted.

Either make it exercise the real `GitRepository -> Kustomization -> HelmRelease`
path (see [docs/e2e-gitea.md](../../../e2e-gitea.md) for the in-cluster-Gitea
approach that needs no reachable remote) or delete it.

## Comments

2026-12-22: Deleted with `tools/gh-disable-workflows.sh` in sibling-alignment 03; flux-conductr has no e2e workflow either.
