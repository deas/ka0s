---
id: KAOS-14
title: 'networking 03: Bump metallb (still v0.13.7)'
status: done
assignee: []
created_date: '2027-01-01T12:32:16Z'
updated_date: '2027-01-01T12:32:19Z'
field_updated_at:
  content: '2027-01-01T12:32:19.573Z'
labels: []
milestone: m-4
dependencies: []
type: task
ordinal: 14000
workflow_history:
  - at: '2027-01-01T12:32:16Z'
    status: done
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
`tf/main.tf` fetches metallb as a raw manifest:

```hcl
data "http" "metallb_native" {
  url = "https://raw.githubusercontent.com/metallb/metallb/v0.13.7/config/manifests/metallb-native.yaml"
}
```

v0.13.7 is from 2022. The install manifest is combined with
`github.com/deas/terraform-modules//kind-metallb` for the address pool, so check
that module still matches whatever CRD version the new release ships.

Note argocd-conductr has since dropped metallb in favour of
`cloud-provider-kind` - worth evaluating instead of a bump. See
networking 01 nodeport-instead-of-loadbalancer (KAOS-13).
<!-- SECTION:DESCRIPTION:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:19Z

---

2026-12-22: Obsolete: MetalLB was deleted in sibling-alignment 07 (cloud-provider-kind).

---
<!-- COMMENTS:END -->
