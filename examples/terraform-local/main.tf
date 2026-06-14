# LOCAL infrastructure — real state you can apply/destroy.
#
# Targets:
#   - the local k3d cluster "azlab" via your kubeconfig (~/.kube/config)
#   - the local Docker daemon
#
# What it creates (all tiny, all local):
#   1. A Kubernetes namespace.
#   2. A Helm release of a small chart into that namespace.
#   3. A local Docker container running nginx (separate from the cluster) to
#      demonstrate the docker provider.
#
# `terraform plan` / `apply` / `destroy` exercise real local state.

# --- Providers ------------------------------------------------------------- #

# Kubernetes provider pointed at the local k3d kubeconfig/context.
provider "kubernetes" {
  config_path    = var.kube_config_path
  config_context = var.kube_context # e.g. "k3d-azlab"; null = current context
}

# Helm provider reuses the same kubeconfig/context.
provider "helm" {
  kubernetes {
    config_path    = var.kube_config_path
    config_context = var.kube_context
  }
}

# Docker provider talks to the local Docker daemon over the default socket.
provider "docker" {}

# --- Kubernetes namespace -------------------------------------------------- #

resource "kubernetes_namespace" "lab" {
  metadata {
    name = var.namespace

    labels = {
      "app.kubernetes.io/managed-by" = "terraform"
      "azure-local-lab"              = "true"
    }
  }
}

# --- Helm release ---------------------------------------------------------- #
# A deliberately tiny chart: Bitnami's nginx. Pinned to a chart version so plans
# are reproducible. Deployed into the namespace created above.

resource "helm_release" "nginx" {
  name       = "lab-nginx"
  namespace  = kubernetes_namespace.lab.metadata[0].name
  repository = "https://charts.bitnami.com/bitnami"
  chart      = "nginx"
  version    = var.nginx_chart_version

  # Keep the footprint minimal: one replica, ClusterIP only.
  set {
    name  = "replicaCount"
    value = "1"
  }

  set {
    name  = "service.type"
    value = "ClusterIP"
  }
}

# --- Local Docker container ------------------------------------------------ #
# Demonstrates the docker provider against the local daemon, independent of the
# cluster. Runs nginx and maps it to a host port.

resource "docker_image" "nginx" {
  name         = "nginx:1.27-alpine"
  keep_locally = true
}

resource "docker_container" "nginx" {
  name  = "azlab-local-nginx"
  image = docker_image.nginx.image_id

  ports {
    internal = 80
    external = var.docker_nginx_host_port
  }
}
