locals {
  repo_root = abspath("${path.module}/..")

  # Flux is read from the files it manages itself from afterwards (ADR 0002),
  # so tofu and Flux install the same operator and FluxInstance.
  flux_operator_docs = [for d in split("\n---\n", file("${local.repo_root}/${var.flux_system_path}/flux-operator.yaml")) : yamldecode(d)]
  flux_operator_url  = one([for d in local.flux_operator_docs : d.spec.url if d.kind == "OCIRepository"])
  flux_operator_tag  = one([for d in local.flux_operator_docs : d.spec.ref.tag if d.kind == "OCIRepository"])
  # the kind cluster when tofu makes one, else the current kubectl context
  kube_context_flag = var.kind_cluster_name != null ? "--kube-context kind-${var.kind_cluster_name}" : ""
  flux_instance     = yamldecode(file("${local.repo_root}/${var.flux_system_path}/flux-instance.yaml"))

  # The Git Server (CONTEXT.md): the in-cluster Gitea by default, read from
  # the files Flux manages it from afterwards, as in flux-conductr.
  gitea_release = yamldecode(file("${local.repo_root}/apps/infra/gitea/release-gitea.yaml")).spec
  gitea_repo    = yamldecode(file("${local.repo_root}/apps/infra/sources/gitea.yaml")).spec.url
  gitea_enabled = var.git_server == "gitea"
  gitops_repo_url = (
    local.gitea_enabled ? "http://gitea-http.gitea.svc.cluster.local:3000/gitea_admin/ka0s.git" :
    var.git_server == "github" ? local.flux_instance.spec.sync.url :
    var.git_server
  )

  # cilium is installed from the Flux HelmRelease's own chart version and values,
  # so the HelmRelease stays the single source of truth (AGENTS.md).
  cilium_spec         = try(yamldecode(file(var.cilium_helmrelease_path))["spec"], null)
  cilium_version      = try(local.cilium_spec["chart"]["spec"]["version"], null)
  cilium_release_name = try(local.cilium_spec["releaseName"], null)
  # NOTE: `merge` is shallow, so the "hubble" key below REPLACES the whole
  # hubble block from the HelmRelease rather than only switching the
  # ServiceMonitors off. That is deliberate - the Prometheus CRDs do not exist
  # at bootstrap - but it does mean the Terraform-installed cilium runs with
  # hubble at chart defaults, and only picks up the repo's hubble config once
  # Flux adopts the release.
  cilium_values = try(yamlencode(merge(
    local.cilium_spec["values"],
    {
      "hubble" = {
        "metrics" = { "serviceMonitor" = { "enabled" = false } },
        "relay"   = { "prometheus" = { "serviceMonitor" = { "enabled" = false } } }
      }
      # Required, not optional. kube-proxy is disabled whenever cilium is the
      # CNI (see kube_proxy_mode below), so nothing programs the 10.96.0.1
      # kubernetes ClusterIP yet and the cilium agent's init container hangs on
      # `dial tcp 10.96.0.1:443: i/o timeout` until helm times out. Point it at
      # the kind node instead - the control-plane container name resolves
      # through docker's embedded DNS on the kind network, so this needs no
      # IP lookup. Single-node only, which is what this module creates.
      "k8sServiceHost" = "${var.kind_cluster_name}-control-plane"
      "k8sServicePort" = 6443
    }
  )), null)
  # We want kind to fully play with kube-prometheus
  kubeadmin_patches = compact([<<EOF
kind: ClusterConfiguration
# configure controller-manager bind address
controllerManager:
  extraArgs:
    bind-address: 0.0.0.0 #Disable localhost binding
#    secure-port: "0"      #Disable the https 
#    port: "10257"         #Enable http on port 10257
# configure etcd metrics listen address
etcd:
  local:
    extraArgs:
      listen-metrics-urls: http://0.0.0.0:2381
# configure scheduler bind address
scheduler:
  extraArgs:
    bind-address: 0.0.0.0  #Disable localhost binding
#    secure-port: "0"       #Disable the https
#    port: "10259"          #Enable http on port 10259
EOF
    ,
    <<EOF
kind: KubeProxyConfiguration
# configure proxy metrics bind address
metricsBindAddress: 0.0.0.0
EOF
  ])

}

resource "kind_cluster" "default" {
  name           = var.kind_cluster_name
  count          = var.kind_cluster_name == null ? 0 : 1
  wait_for_ready = false # true # false likely needed for cilium bootstrap
  kind_config {
    kind        = "Cluster"
    api_version = "kind.x-k8s.io/v1alpha4"

    node {
      role  = "control-plane"
      image = var.kind_cluster_image
      dynamic "extra_mounts" {
        for_each = var.extra_mounts
        content {
          container_path = extra_mounts.value["container_path"]
          host_path      = extra_mounts.value["host_path"]
        }
      }
      # The default range is indeed 30000-32767 but it can be changed by setting the --service-node-port-range 
      dynamic "extra_port_mappings" {
        for_each = var.extra_port_mappings
        content {
          container_port = extra_port_mappings.value["container_port"]
          host_port      = extra_port_mappings.value["host_port"]
        }
        # optional: set the bind address on the host
        # 0.0.0.0 is the current default
        # listen_address = "127.0.0.1"
        # optional: set the protocol to one of TCP, UDP, SCTP.
        # TCP is the default
        # protocol =  "TCP"
      }
      kubeadm_config_patches = local.kubeadmin_patches
    }
    #node {
    #  role = "worker"
    #  image = "kindest/node:v1.19.1"
    #}
    networking {
      disable_default_cni = var.cilium_helmrelease_path != null                       # do not install kindnet for cilium
      kube_proxy_mode     = var.cilium_helmrelease_path != null ? "none" : "iptables" # do not run kube-proxy for cilium
    }
  }
  # wait_for_ready is off (no CNI until cilium), so wait for the control plane here
  provisioner "local-exec" {
    command = "kubectl -n kube-system wait --timeout=180s --for=condition=ready pod -l tier=control-plane"
  }
}

# Be careful with this module. It will patch coredns configmap ;)
module "coredns" {
  # version
  # source          = "../../terraform-modules/coredns"
  source = "github.com/deas/terraform-modules//coredns?ref=381857f23ebe471ae34c158ef31382ff58fd1d40"
  hosts  = var.dns_hosts
  count  = var.dns_hosts != null ? 1 : 0
}

# Bare minimum to get CNI up here (Won't work via flux)
resource "helm_release" "cilium" {
  count      = var.cilium_helmrelease_path != null ? 1 : 0 # var.cilium_version != null ? 1 : 0
  name       = local.cilium_release_name
  repository = "https://helm.cilium.io"
  chart      = "cilium"
  version    = local.cilium_version # var.cilium_version
  namespace  = "kube-system"
  values     = [local.cilium_values]
  # file("../apps/infra/cilium/values-cilium.yaml")]
  # values     = [file("cilium-values.yaml")]
}

# Installed once with the helm CLI, then Flux owns and upgrades it from
# flux-system/flux-operator.yaml (ADR 0002). A helm_release here broke every
# later plan: Flux records the chart's OCI digest in the release version
# (0.65.0+<digest>) and the provider re-resolves the chart at that version,
# a tag that does not exist (tooling-dx 08).
resource "terraform_data" "flux_operator" {
  provisioner "local-exec" {
    command = <<-EOT
      helm ${local.kube_context_flag} -n flux-system status flux-operator >/dev/null 2>&1 ||
      helm ${local.kube_context_flag} -n flux-system install flux-operator \
        ${local.flux_operator_url} --version ${local.flux_operator_tag} --create-namespace --wait
    EOT
  }
  depends_on = [helm_release.cilium]
}

# Clusters made before tooling-dx 08 have the release in state: forget it,
# leaving it installed for Flux.
removed {
  from = helm_release.flux_operator
  lifecycle {
    destroy = false
  }
}

# Applied before Flux, e.g. local-proxy's ca-certs ConfigMap that the
# FluxInstance patches mount (`make create-ca-res`).
data "kubectl_file_documents" "bootstrap" {
  count   = var.bootstrap_path != null ? 1 : 0
  content = file(var.bootstrap_path)
}

resource "kubectl_manifest" "bootstrap" {
  for_each   = var.bootstrap_path != null ? data.kubectl_file_documents.bootstrap[0].manifests : {}
  yaml_body  = each.value
  depends_on = [terraform_data.flux_operator]
}

# Always there, so the Kustomizations' decryption works without the key as
# long as nothing they apply is encrypted; with the key file, it holds it.
resource "kubernetes_secret_v1" "sops_gpg" {
  metadata {
    name      = "sops-gpg"
    namespace = "flux-system"
  }
  data       = fileexists(var.sops_gpg_key_path) ? { "sops.asc" = file(var.sops_gpg_key_path) } : {}
  depends_on = [terraform_data.flux_operator]
}

resource "random_password" "gitea_receiver_token" {
  length  = 32
  special = false
}

# The Receiver (flux-system/receiver-gitea.yaml) checks Gitea's push hook
# against this token.
resource "kubernetes_secret_v1" "gitea_receiver_token" {
  metadata {
    name      = "gitea-receiver-token"
    namespace = "flux-system"
  }
  data = {
    token = random_password.gitea_receiver_token.result
  }
  depends_on = [terraform_data.flux_operator]
}

resource "helm_release" "gitea" {
  count            = local.gitea_enabled ? 1 : 0
  name             = local.gitea_release.releaseName
  repository       = local.gitea_repo
  chart            = "gitea"
  version          = local.gitea_release.chart.spec.version
  namespace        = "gitea"
  create_namespace = true
  values           = [yamlencode(local.gitea_release.values)]
  depends_on       = [helm_release.cilium]
}

# Flux's first sync reads the Git Server, so the current branch goes there
# first; every apply pushes it again.
resource "terraform_data" "gitea_push" {
  count            = local.gitea_enabled ? 1 : 0
  triggers_replace = [timestamp()]
  provisioner "local-exec" {
    command = "${local.repo_root}/tools/gitea push"
    environment = {
      KIND_CLUSTER = var.kind_cluster_name
    }
  }
  depends_on = [helm_release.gitea]
}

# Flux posts each sync result to Gitea as a commit status with this token.
resource "terraform_data" "gitea_status_token" {
  count            = local.gitea_enabled ? 1 : 0
  triggers_replace = [timestamp()]
  provisioner "local-exec" {
    command = "${local.repo_root}/tools/gitea status-token"
    environment = {
      KIND_CLUSTER = var.kind_cluster_name
    }
  }
  depends_on = [terraform_data.gitea_push, terraform_data.flux_operator]
}

resource "kubectl_manifest" "flux_instance" {
  yaml_body = yamlencode(merge(local.flux_instance, {
    spec = merge(local.flux_instance.spec, {
      sync = merge(local.flux_instance.spec.sync, { url = local.gitops_repo_url })
    })
  }))
  depends_on = [
    terraform_data.flux_operator,
    kubectl_manifest.bootstrap,
    kubernetes_secret_v1.gitea_receiver_token,
    kubernetes_secret_v1.sops_gpg,
    terraform_data.gitea_push,
    terraform_data.gitea_status_token,
  ]
}
