# The proxy/custom-CA env: `make cluster-proxy-up` (tofu workspace "local-proxy").
#
# Reconciled from envs/local-proxy/, which patches HTTPS_PROXY/NO_PROXY and a
# ca-certs ConfigMap mount into the flux controllers. See the "Proxy / Custom CA
# support" section of the README.
#
# Distinct kind_cluster_name on purpose: separate tofu workspace AND separate
# docker container, so this can coexist with the plain `local` cluster instead of
# colliding with it.
kind_cluster_name       = "ka0s-proxy"
flux_kustomization_path = "../envs/local-proxy/flux-system"

# Needed for the custom-CA path - generate it first with `make create-ca-res`.
# bootstrap_path = "../target/manifest-ca-certs.yaml"

# The terraform coredns module patches the coredns ConfigMap so proxy.local
# resolves in-cluster. Point this at your own proxy.
# dns_hosts = { "192.168.1.121" = "proxy.local" }
