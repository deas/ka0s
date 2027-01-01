---
id: KAOS-15
title: 'networking 04: metallb bootstrap fails on a dual-stack docker `kind` network'
status: done
assignee: []
created_date: '2027-01-01T12:32:16Z'
updated_date: '2027-01-01T12:32:19Z'
field_updated_at:
  content: '2027-01-01T12:32:19.624Z'
labels: []
milestone: m-4
dependencies: []
type: task
ordinal: 15000
workflow_history:
  - at: '2027-01-01T12:32:16Z'
    status: done
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
`make cluster-up` fails at plan time as soon as `var.metallb` is true (the default),
after the kind cluster itself has come up:

```
Error: Invalid function argument
  on .terraform/modules/metallb_config/kind-metallb/main.tf line 14, in locals:
  14:   subnet_start = join(".", slice(split(".", data.external.ipam.result["Subnet"]), 0, 2))
Invalid value for "end_index" parameter: end index must not be greater than the
length of the list.
```

### Cause

`github.com/deas/terraform-modules//kind-metallb` derives the metallb address pool
from the docker network, hardcoding IPAM config **index 0** and assuming IPv4:

```hcl
data "external" "ipam" {
  program = ["docker", "network", "inspect", "--format",
             "{{ json (index .IPAM.Config 0) }}", var.network_name]
}
```

Modern `kind` creates a **dual-stack** network, and IPv6 sorts first:

```console
$ docker network inspect kind --format '{{json .IPAM}}'
{"Config":[{"Subnet":"fc00:f853:ccd:e793::/64","Gateway":"fc00:f853:ccd:e793::1"},
           {"Subnet":"172.18.0.0/16","Gateway":"172.18.0.1"}]}
```

So `Subnet` is `fc00:f853:ccd:e793::/64`, `split(".", …)` returns a single-element
list, and `slice(…, 0, 2)` blows up. Nothing to do with IPv6 support in metallb —
the module just picks the wrong config entry.

### Workaround

`tofu apply -var metallb=false` gets past it, at the cost of every LoadBalancer
service staying `<pending>` — which means no Litmus portal IP, so
`make connect-chaos-infra` cannot run either (the ChaosCenter endpoint has to be
reachable from both the host and inside the cluster).

Deleting and recreating the docker `kind` network IPv4-only also works, but `kind`
recreates it dual-stack.

### Fix options

1. **Upstream**: make the module select the first IPv4 entry rather than index 0 —
   `[for c in .IPAM.Config : c if !strcontains(c.Subnet, ":")][0]`, or expose the
   index as a variable. Cleanest, and the module is ours
   (`github.com/deas/terraform-modules`).
2. **Here**: compute the pool in `tf/main.tf` and drop `module.metallb_config`. Costs
   us the shared module.
3. **Sidestep**: drop metallb for `cloud-provider-kind`, which is what the sibling
   argocd-conductr did (commit `0a8b057`, *"remove MetalLB, prefer
   cloud-provider-kind on kind"*). See networking 03 metallb-bump (KAOS-14) and
   networking 01 nodeport-instead-of-loadbalancer (KAOS-13) — all three are the same decision about how
   local LoadBalancers should work.

Note the module is pinned at `?ref=main`, so this class of surprise recurs — same
root cause as tooling-dx 05 collapse-kubectl-providers (KAOS-53).
<!-- SECTION:DESCRIPTION:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:19Z

---

2026-12-22: Obsolete: MetalLB was deleted in sibling-alignment 07 (cloud-provider-kind). A fresh `make cluster-up` gets past this point now.

---
<!-- COMMENTS:END -->
