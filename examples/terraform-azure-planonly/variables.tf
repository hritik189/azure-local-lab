variable "location" {
  description = "Azure region for all resources."
  type        = string
  default     = "eastus"
}

variable "resource_group_name" {
  description = "Name of the resource group."
  type        = string
  default     = "rg-azlab-demo"
}

variable "storage_account_name" {
  description = <<-EOT
    Storage account name. Must be globally unique, 3-24 chars, lowercase
    letters and numbers only. Change this before any real plan.
  EOT
  type        = string
  default     = "stazlabdemo0001"

  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.storage_account_name))
    error_message = "Must be 3-24 lowercase alphanumeric characters."
  }
}

variable "aks_cluster_name" {
  description = "Name of the AKS cluster."
  type        = string
  default     = "aks-azlab-demo"
}

variable "aks_dns_prefix" {
  description = "DNS prefix for the AKS cluster API server."
  type        = string
  default     = "azlabdemo"
}

variable "kubernetes_version" {
  description = "Kubernetes version for AKS (null = AKS default)."
  type        = string
  default     = null
}

variable "aks_node_count" {
  description = "Number of nodes in the default node pool."
  type        = number
  default     = 1
}

variable "aks_vm_size" {
  description = "VM size for the default node pool."
  type        = string
  default     = "Standard_D2s_v3"
}
