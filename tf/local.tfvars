# The default env: `make cluster-up` (tofu workspace "local").
#
# Reconciled from envs/local/. See sample.tfvars for the full set of knobs and
# tf/README.md for the generated variable table.
kind_cluster_name = "ka0s"

# Defaults that apply here, spelled out because they are the interesting ones:
#   flux_kustomization_path = "../envs/local/flux-system"
#   cilium_helmrelease_path = "../apps/infra/cilium/release-cilium.yaml"
#   metallb                 = true
