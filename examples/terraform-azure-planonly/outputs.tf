output "resource_group_name" {
  description = "Name of the resource group."
  value       = azurerm_resource_group.lab.name
}

output "storage_account_name" {
  description = "Name of the storage account."
  value       = azurerm_storage_account.lab.name
}

output "aks_cluster_name" {
  description = "Name of the AKS cluster."
  value       = azurerm_kubernetes_cluster.lab.name
}

# NOTE: the kube_config is sensitive; only available after a real apply (which
# you should NOT do here). Marked sensitive for correctness/learning.
output "aks_kube_config_raw" {
  description = "Raw kubeconfig for the AKS cluster (post-apply only)."
  value       = azurerm_kubernetes_cluster.lab.kube_config_raw
  sensitive   = true
}
