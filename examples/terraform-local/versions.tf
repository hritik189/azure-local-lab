# Terraform + provider version pinning for the LOCAL infra example.
#
# This uses the default LOCAL backend (state in ./terraform.tfstate). No remote
# backend, no Azure — everything targets the local k3d cluster "azlab" and the
# local Docker daemon.

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.31"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.14"
    }
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}
