# https://github.com/hashicorp/terraform/issues/28580#issuecomment-831263879
terraform {
  required_version = ">= 1.2"

  required_providers {
    kind = {
      source  = "tehcyx/kind"
      version = ">= 0.0.14"
    }
    /*
    github = {
      source  = "integrations/github"
      version = ">= 4.5.2"
    }*/
    # Upper bounds matter here. These were open-ended `>= 2.x`, which let a
    # `tofu init -upgrade` pull the v3 majors - and helm v3 turned the nested
    # `kubernetes` block into an attribute, so the old syntax stopped parsing.
    # Pinned to the v3 line (matching the sibling argocd-conductr repo) with the
    # next major fenced off.
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = ">= 3.0.0, < 4.0.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = ">= 3.0.0, < 4.0.0"
    }
    # Two kubectl providers, deliberately. github.com/deas/terraform-modules is
    # pinned at ?ref=main and has drifted apart internally: its coredns/metallb/
    # kind-metallb modules now require alekc/kubectl (the maintained fork) while its
    # flux module still requires gavinbunney/kubectl. No single root provider
    # satisfies both, and terraform matches provider *source*, not schema
    # compatibility - so each module gets mapped to the one it declares. See the
    # `providers = { ... }` blocks in main.tf.
    #
    # Collapse this back to one entry once the upstream modules agree (alekc is the
    # right target; the sibling argocd-conductr repo is already alekc-only).
    kubectl = {
      source  = "gavinbunney/kubectl"
      version = ">= 1.10.0"
    }
    kubectlalekc = {
      source  = "alekc/kubectl"
      version = ">= 2.1.0"
    }
    kustomization = {
      source  = "kbst/kustomization"
      version = ">= 0.9.0"
    }
    http = {
      source  = "hashicorp/http"
      version = ">= 3.2"
    }
    null = {
      source  = "hashicorp/null"
      version = ">= 3.2"
    }
    /* flux = {
      source  = "fluxcd/flux"
      version = ">= 0.0.13"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "3.1.0"
    }*/
  }
}