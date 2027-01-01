---
id: KAOS-17
title: 'networking 06: kube-proxy was absent and nothing replaced it'
status: done
assignee: []
created_date: '2027-01-01T12:32:16Z'
updated_date: '2027-01-01T12:32:19Z'
field_updated_at:
  content: '2027-01-01T12:32:19.732Z'
labels: []
milestone: m-4
dependencies: []
type: task
ordinal: 17000
workflow_history:
  - at: '2027-01-01T12:32:16Z'
    status: done
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
**Fixed** in the same change that found it. Recorded because the symptom was misfiled as
an unrelated known issue for a long time.

### What was wrong

`tf/main.tf` sets `kube_proxy_mode = "none"` whenever cilium is the CNI, so kube-proxy is
not merely bypassed — it does not exist:

```console
$ kubectl -n kube-system get pods -l k8s-app=kube-proxy
No resources found in kube-system namespace.
```

But `apps/infra/cilium/release-cilium.yaml` never set `kubeProxyReplacement`, and the
chart default is `false`:

```console
$ cilium-dbg status | grep KubeProxyReplacement
KubeProxyReplacement:    False
```

So nothing implemented Services for **host-network** traffic.

### Why it hid

Pod-to-pod ClusterIP kept working — cilium does per-endpoint load balancing regardless of
this flag. CoreDNS worked, HelmReleases installed, the cluster looked healthy.

What broke is anything reaching a Service from the host network namespace. The most
visible case is the apiserver calling an admission webhook:

```
Error creating: Internal error occurred: failed calling webhook
"object.sidecar-injector.istio.io": failed to call webhook: Post
"https://istiod.istio-system.svc:443/inject?timeout=10s": context deadline exceeded
```

The `istio-ingress` ReplicaSet therefore never created a pod — `DESIRED 1, CURRENT 0`,
retrying `FailedCreate` indefinitely, while the Deployment reported
`MinimumReplicasUnavailable`.

### The misdiagnosis

README carried this for a long time:

> Istio Ingress appears to have an image pulling issue, so it takes a while to come up.

It was not the images, and it was not slow — it was never coming up. The images were
present on the node the whole time; no pod was ever created to pull them.

`prometheus-kube-prometheus-admission` is the other webhook behind a ClusterIP and was
presumably tolerating failures silently.

### Fix

```yaml
# apps/infra/cilium/release-cilium.yaml
kubeProxyReplacement: true
```

Depends on `k8sServiceHost` / `k8sServicePort`, which
networking 05 flux-adoption-drops-k8sservicehost (KAOS-16) made permanent in the same pass. Terraform's
shallow `merge` preserves this key (it only overrides `hubble` and the `k8sService*`
keys) — verified with `tofu console`.

Confirmed on a live cluster: after the agent picked it up,

```
KubeProxyReplacement:    True   [eth0 172.18.0.6 … (Direct Routing)]
```

and the very next `istio-ingress` ReplicaSet logged `SuccessfulCreate` instead of
`FailedCreate`.

### Note for live clusters

`kube-proxy-replacement` lives in the `cilium-config` ConfigMap, not the DaemonSet pod
template, so flipping it on an existing cluster does **not** roll the agents by itself —
it needs `kubectl -n kube-system rollout restart ds/cilium`. A cluster built from scratch
starts with the correct value and needs nothing.
<!-- SECTION:DESCRIPTION:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:19Z

---

2026-12-23 — Closed by a human's call, after a re-check on the live cluster:
`kubeProxyReplacement: true` in `release-cilium.yaml`, `cilium-dbg status` reports
`KubeProxyReplacement: True`, and there is no kube-proxy pod. The note for live
clusters is superseded: the release sets `rollOutCiliumPods: true`
(sibling-alignment 12), so a `cilium-config` change rolls the agents by itself.

---
<!-- COMMENTS:END -->
