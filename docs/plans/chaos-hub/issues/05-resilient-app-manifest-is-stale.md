# app-manifest/resilient-sock-shop.yaml is semantically stale

Status: needs-triage
Blocked by: none

`app-manifest/` is pre-rendered output of the `apps/apps/sock-shop/flavours/*` overlays
(the litmus runner image has no `kustomize`/`git`, see
[[04-remote-kustomize-in-workflow]]). The **resilient** file has drifted from its
overlay — not in ordering, in *content*:

| | resources | databases | ServiceMonitors |
| --- | --- | --- | --- |
| `kustomize build apps/apps/sock-shop/flavours/resilient` | 37 | 4 × `Deployment` | 7 |
| committed `app-manifest/resilient-sock-shop.yaml` | 30 | 4 × `StatefulSet` | 0 |

So the resilient scenario currently deploys StatefulSet databases and **no**
ServiceMonitors, while the overlay it claims to be rendered from says Deployments with
ServiceMonitors. Anything reading sock-shop metrics is only correct for the `weak`
flavour.

`app-manifest/weak-sock-shop.yaml` is fine — it matches its overlay exactly (37/37).

## This is pre-existing, and predates the envs/ layout rename

Verified by rendering the overlay at `27ff70f` (the commit before the rename) and
comparing: the pre-rename and post-rename renders are **identical** at 37 resources
each, and both already differed from the committed file. The rename only rewrote the
overlay's relative path (`../weak-sock-shop` → `../weak`).

The note in `AGENTS.md` about a regen producing "a large but semantically empty
reordering diff" is therefore only true for `weak`.

## Fix

```sh
make render-app-manifests
```

But **decide before committing it**: this changes what the resilient chaos scenario
actually deploys (StatefulSets → Deployments, plus 7 new ServiceMonitors). Faults that
target `StatefulSet` kinds in the resilient flavour would stop matching. Check
`experiments/sock-shop/experiment.yaml` and `assets/litmus/` for kind-sensitive
selectors first.

Also worth noting `apps/apps/sock-shop/flavours/resilient/db.yaml` is unreferenced by
that overlay's `kustomization.yaml` — it is very likely the StatefulSet definition that
the committed manifest was rendered from, left behind when the overlay changed. See
[[../tooling-dx/07-duplicate-and-orphaned-manifests]].
