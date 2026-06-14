# AZURE PLAN-ONLY infrastructure model.
#
# !!! DO NOT APPLY !!!
# These are real azurerm resources defined so you can learn their HCL shape.
# Run `terraform validate` and `terraform plan` only. `plan` will need
# credentials (`az login`) to reach the Azure management API; without them it
# fails at provider auth — that is expected and fine. The learning value is the
# resource schema, not deploying anything.

# --- Resource group -------------------------------------------------------- #

resource "azurerm_resource_group" "lab" {
  name     = var.resource_group_name
  location = var.location

  tags = local.common_tags
}

# --- Storage account ------------------------------------------------------- #
# Mirrors a real general-purpose v2 account.

resource "azurerm_storage_account" "lab" {
  name                     = var.storage_account_name
  resource_group_name      = azurerm_resource_group.lab.name
  location                 = azurerm_resource_group.lab.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  account_kind             = "StorageV2"

  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false

  tags = local.common_tags
}

# --- AKS cluster ----------------------------------------------------------- #
# A modest single-node-pool cluster with sensible defaults.

resource "azurerm_kubernetes_cluster" "lab" {
  name                = var.aks_cluster_name
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name
  dns_prefix          = var.aks_dns_prefix
  kubernetes_version  = var.kubernetes_version

  default_node_pool {
    name       = "default"
    node_count = var.aks_node_count
    vm_size    = var.aks_vm_size
  }

  # System-assigned managed identity is the modern default for AKS.
  identity {
    type = "SystemAssigned"
  }

  network_profile {
    network_plugin = "azure"
  }

  tags = local.common_tags
}

# --- Shared tags ----------------------------------------------------------- #

locals {
  common_tags = {
    environment = "lab"
    managed_by  = "terraform"
    purpose     = "plan-only-learning"
  }
}
