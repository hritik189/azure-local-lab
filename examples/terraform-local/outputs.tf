output "namespace" {
  description = "The Kubernetes namespace created for the lab."
  value       = kubernetes_namespace.lab.metadata[0].name
}

output "helm_release_name" {
  description = "Name of the deployed Helm release."
  value       = helm_release.nginx.name
}

output "helm_release_status" {
  description = "Status of the deployed Helm release."
  value       = helm_release.nginx.status
}

output "docker_nginx_url" {
  description = "URL for the local Docker nginx container."
  value       = "http://localhost:${var.docker_nginx_host_port}"
}
