variable "kube_config_path" {
  description = "Path to the kubeconfig file for the local k3d cluster."
  type        = string
  default     = "~/.kube/config"
}

variable "kube_context" {
  description = <<-EOT
    kubeconfig context to use. For a k3d cluster named "azlab" this is usually
    "k3d-azlab". Leave null to use whatever context is currently selected.
  EOT
  type        = string
  default     = "k3d-azlab"
}

variable "namespace" {
  description = "Kubernetes namespace to create for the lab resources."
  type        = string
  default     = "azlab-demo"
}

variable "nginx_chart_version" {
  description = "Pinned Bitnami nginx Helm chart version (reproducible plans)."
  type        = string
  default     = "18.1.0"
}

variable "docker_nginx_host_port" {
  description = "Host port to expose the local Docker nginx container on."
  type        = number
  default     = 8088
}
