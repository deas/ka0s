# Copilot instructions

A **Chaos Engineering environment** around [LitmusChaos](https://litmuschaos.io/),
deployed GitOps-style with **Flux** onto a `kind` cluster bootstrapped by **OpenTofu**.
Almost no application code — mostly Kustomize + Flux `HelmRelease` manifests, OpenTofu,
and Bash. The repo also **acts as a ChaosHub**. See `AGENTS.md` and `README.md` for full
detail.

## How change works

State is **declarative**: edit manifests, commit, let Flux reconcile. Do not
`kubectl apply` to mutate cluster state except during bootstrap, or where a manifest
provably cannot be committed (the Litmus execution plane).

Flux is **self-managing**: the Flux Operator installs it from
`envs/<env>/flux-system/flux-instance.yaml`, and Flux reconciles that directory too
(ADR 0002). A Flux upgrade is one version edit there; patching the live sync URL
reverts, so change it in git.

## Layout

- `envs/<env>/` — Flux entrypoint, **bootstrap manifests only**. `infrastructure.yaml`
  and `apps.yaml` hold one Flux `Kustomization` per component with `dependsOn`.
  Envs: `local` (default), `local-proxy`.
- `apps/infra/<component>/` — platform components (`sources`, `observability`, `istio`,
  `gateway-api`, `gateway`, `gitea`, `metrics-server`, `cilium`). One dir per component;
  an `envs/<class>/` overlay only where it actually varies per cluster.
- `apps/apps/<app>/` — workloads (`litmus`, `litmus-connect`, `monitoring`, `loadtest`,
  `doom`, `sock-shop` as `base/` + `flavours/{weak,resilient}/`; `astronomy-shop` is
  dormant, no Kustomization).
- `experiments/`, `faults/` — the ChaosHub. **The directory names are the contract** —
  do not restructure. A wrong name reports zero faults rather than erroring.
- `app-manifest/` — pre-rendered sock-shop, applied by the chaos workflow, not Flux.
  Regenerate with `make render-app-manifests`.
- `tools/` — Bash helpers. `tf/` — the OpenTofu module (cluster-lifecycle engine).
- `docs/` — `workflow.md` (the loops), `chaos-infrastructure.md`, `chaoshub.md`,
  `litmus-api.md`, `agents/`.
- `docs/backlog/` — Tickets (`docs/agents/issue-tracker.md`); `docs/plans/<slug>/` —
  Plans; `docs/TODO.md` — older loose ends, frozen. No external tracker.

## Front door

The root `Makefile`. `make cluster-up` / `cluster-proxy-up` / `cluster-down` wrap
`tf/`, selecting the `tofu` workspace and tfvars per `ENV` — never run `tofu workspace`
directly. `make` lists everything; `make cluster-urls` prints every UI behind the one
Gateway with its login, `make open-app` opens the Litmus portal.

Flux syncs from the **Git Server** picked by `GIT_SERVER` at `cluster-up`: the
in-cluster Gitea by default. The edit loop is **commit, then `make gitea-push`** — only
committed state is pushed, as `main`, and Gitea's hook makes Flux sync at once.
`main` is the only long-lived branch and the Tracked Branch every file names (ADR
0004, checked by `make test-unit`). The Release, `git push origin main` after
`make test` passed, is the human's: an agent hands back a pushed `feature-*` branch; `GIT_SERVER=github` runs that, not the checkout. The loops are
in `docs/workflow.md`; agents work in worktrees cut from `main` (AGENTS.md).

CI gates: `make fmt` (`tofu fmt`), `make lint` (`go vet`, `tflint`), `make check-tickets`, `make test-unit`, `make test-prom-rules`, `make validate`
(`tools/validate.sh`), `make rehearsal` (the Sync Rehearsal: what Flux would deploy, applied
to a throwaway API server; it also gates `make gitea-push`). `make test` is the Baseline check against the live cluster. Tools are pinned in `.tool-versions` and installed with `mise`, the only tool manager (no nix flake).

## Gotchas that look like something else

- **Flux connects the execution plane**: 3.x split ChaosCenter from the Chaos
  Infrastructure, and the `litmus-connect` Job (ADR 0001) registers it, applies its
  subscriber manifest and registers the ChaosHub on every reconcile.
  `CHAOS_GRAPH_QL_ENDPOINT` (note the odd spelling; envconfig splits the acronym) must
  be set.
- **ChaosCenter 3.x refuses every authenticated API call** until the initial
  `admin`/`litmus` password is rotated; the Job rotates it to a generated one in the
  `litmus-admin` Secret (`make litmus-login`).
- **Flux runs postBuild envsubst in strict mode**, so a literal `$VAR` in a vendored
  manifest fails the *whole* Kustomization. Opt such a resource out with a
  `kustomize.toolkit.fluxcd.io/substitute: disabled` annotation.
- **`validate.sh` needs mikefarah `yq`**, not the python jq-wrapper of the same name.
- **Flux 2.9+ requires Kubernetes ≥ 1.33**; the kind node image is pinned at v1.36.4
  (`tf/variables.tf`), a Shared Component kept at flux-conductr's version.
- **`tf/` declares two kubectl providers on purpose** — the upstream modules disagree.

## Coding principles

Simple, readable, intent-revealing names; small single-purpose functions; few
arguments; comments only where they add what the code cannot say. Handle errors
properly. Prefer pure functions, immutability, composition and declarative code. No
OOP.
