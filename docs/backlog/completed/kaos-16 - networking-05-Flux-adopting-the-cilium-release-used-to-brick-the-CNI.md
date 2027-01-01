---
id: KAOS-16
title: 'networking 05: Flux adopting the cilium release used to brick the CNI'
status: done
assignee: []
created_date: '2027-01-01T12:32:16Z'
updated_date: '2027-01-01T12:32:19Z'
field_updated_at:
  content: '2027-01-01T12:32:19.676Z'
labels: []
milestone: m-4
dependencies: []
type: task
ordinal: 16000
workflow_history:
  - at: '2027-01-01T12:32:16Z'
    status: done
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
**Fixed** in the same change that found it — this file records the failure mode, because
it is subtle and the fix is easy to undo by accident.

### Symptom

A live `make cluster-up` reached the point where Flux adopts the Terraform-installed
cilium release, and then the whole cluster quietly stopped being able to start new pods:

```
$ kubectl -n kube-system get pods -l k8s-app=cilium
cilium-nk4s2   0/1   Init:0/6   5 restarts

$ kubectl -n kube-system get helmrelease cilium
Ready=False: Helm upgrade failed … timeout waiting for:
  [DaemonSet/kube-system/cilium status: 'InProgress', …]
```

Everything needing a *new* pod sandbox failed, while already-running pods were fine —
which is what makes it hard to read:

```
FailedCreatePodSandBox … plugin type="cilium-cni" failed (add):
  unable to connect to Cilium agent: … dial unix /var/run/cilium/cilium.sock:
  connect: no such file or directory
```

That cascaded a long way from the actual cause: local-path-provisioner's helper pod
could not start → `datadir-litmus-mongodb-0` stayed `Pending` → the litmus Helm install
hit its 5m timeout → Flux uninstall-remediated it → the `litmus` Kustomization failed
its 10m health check. Four layers of plausible-looking wrong answers.

### Cause

`apps/infra/cilium/release-cilium.yaml` did not carry `k8sServiceHost` /
`k8sServicePort`. Only `tf/main.tf` injected them, via the shallow `merge`:

```
$ tofu console -var-file=local.tfvars <<< 'local.cilium_values' | grep k8sService
k8sServiceHost: ka0s-control-plane
k8sServicePort: 6443
```

kube-proxy is disabled whenever cilium is the CNI (`kube_proxy_mode = "none"`), so the
only thing that programs the `10.96.0.1` kubernetes ClusterIP **is cilium itself**. When
Flux adopted the release it upgraded using the repo's values, dropping both keys, and the
restarted agent tried to reach the apiserver through the ClusterIP that its own absence
had unprogrammed:

```
level=info msg="Establishing connection to apiserver" ipAddr=https://10.96.0.1:443
level=info msg="Establishing connection to apiserver" ipAddr=https://10.96.0.1:443
```

A deadlock, not a timeout. `AGENTS.md` already documented why *Terraform* needs these
keys at bootstrap; what was missing is that the **Flux** side needs them just as much,
for the same reason, forever.

### Why it surfaced now

The defect is pre-existing: before the `envs/` layout rename, cilium was reconciled by
`infra-configs` from the very same `release-cilium.yaml`, so adoption dropped the same
keys. What changed is the gate. `infra-configs` waited on *all* of `infra-controllers`
(sources + observability + istio + knative); the per-component `infra-cilium` waits only
on `infra-observability`. The narrower, more correct gate removed an accidental delay
that had been making this fire less often.

### Fix

`k8sServiceHost` / `k8sServicePort` now live in the HelmRelease, with the cluster name
supplied per env by `postBuild.substitute`:

```yaml
# apps/infra/cilium/release-cilium.yaml
k8sServiceHost: ${cluster_name}-control-plane
k8sServicePort: 6443
```

```yaml
# envs/local/infrastructure.yaml (infra-cilium), envs/local-proxy likewise
postBuild:
  substitute:
    cluster_name: ka0s        # ka0s-proxy for local-proxy
```

This finally gives `postBuild.substitute` a real job — the other variables
(`gitops_branch`, `env`, `aws_acc_id`) are still vestigial. Strict-mode envsubst means a
missing `cluster_name` now fails the Kustomization loudly rather than silently dropping
the key again.

Terraform's shallow `merge` still overrides both with concrete values at bootstrap, since
it cannot envsubst — verified with `tofu console`.

### Don't regress it

- Adding a new env means adding `cluster_name` to its `infra-cilium`
  `postBuild.substitute`, matching that env's `kind_cluster_name`.
- Do not "clean up" the vestigial substitute variables without noticing that
  `cluster_name` is not one of them.
- `envs/production` has no `infra-cilium` (cilium here is kind-specific), so it needs
  nothing.
<!-- SECTION:DESCRIPTION:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:19Z

---

2026-12-23 — Closed by a human's call, after a re-check on the live cluster (Flux
owns the cilium release, Ready, chart 1.20.6): `release-cilium.yaml` still carries
`k8sServiceHost: ${cluster_name}-control-plane` / `k8sServicePort: 6443`, both envs
substitute `cluster_name` matching their `kind_cluster_name` (`ka0s`, `ka0s-proxy`),
and the agent runs with `KUBERNETES_SERVICE_HOST=ka0s-control-plane`. Since this was
written, `envs/production` and Knative are gone, and the env headers name
`cluster_name` as the one live substitute variable.

---
<!-- COMMENTS:END -->
