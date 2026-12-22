variable "kind_cluster_name" {
  type        = string
  description = "Cluster name"
  default     = null
  # default     = "ka0s"
}

variable "kind_cluster_image" {
  # Flux 2.9.x requires Kubernetes >= 1.33, so v1.25.8 is no longer an option.
  # kind v0.32.0 also ships v1.34.8, v1.35.5 and v1.36.1 node images.
  type    = string
  default = "kindest/node:v1.33.12"
}

variable "bootstrap_path" {
  type        = string
  default     = null
  description = "Bootstrap path to yaml we apply before flux"
}

variable "git_server" {
  type        = string
  description = "Where Flux syncs from: gitea (the in-cluster Git Server, pushed the current branch), github, or a repo URL"
  default     = "gitea"
}

variable "flux_system_path" {
  type        = string
  default     = "envs/local/flux-system"
  description = "Repo-relative directory holding the Env's flux-operator.yaml and flux-instance.yaml"
}

variable "dns_hosts" {
  type    = map(string)
  default = null
}

variable "extra_mounts" {
  type    = list(map(string))
  default = []
}

variable "extra_port_mappings" {
  type = list(map(string))
  default = [
    /*
    {
      container_port = 30080
      host_port      = 3000 # Grafana
    },
    {
      container_port = 30180
      host_port      = 3100 # Loki
    },
    {
      container_port = 30280
      host_port      = 9411 # Zipkin
    },
    {
      container_port = 30380
      host_port      = 10080 # Istio-Ingress
    },
    {
      container_port = 30480
      host_port      = 10180 # Litmus-Server
    },
    {
      container_port = 30580
      host_port      = 10280 # Hubble-UI
    }
*/
  ]
}

variable "cilium_helmrelease_path" {
  type    = string
  default = "../apps/infra/cilium/release-cilium.yaml"
}

