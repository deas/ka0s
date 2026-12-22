# Bump metallb (still v0.13.7)

Status: done
Blocked by: none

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
[[01-nodeport-instead-of-loadbalancer]].

## Comments

2026-12-22: Obsolete: MetalLB was deleted in sibling-alignment 07 (cloud-provider-kind).
