# Provider pinning for the AZURE PLAN-ONLY example.
#
# !!! PLAN-ONLY !!!
# This config models REAL Azure resources so you can learn the HCL/resource
# schema. It is meant ONLY for `terraform validate` and `terraform plan`.
# NEVER `terraform apply` — there is no subscription wired up, and the lab guard
# hook blocks apply here anyway.

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.100"
    }
  }
}

provider "azurerm" {
  features {}

  # skip_provider_registration avoids the provider trying to register resource
  # providers on a subscription during plan — helpful when you only intend to
  # validate/plan and may not have registration rights.
  skip_provider_registration = true
}
