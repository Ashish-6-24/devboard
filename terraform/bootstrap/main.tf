# Creates the Azure Storage Account & container holding ../ Terraform state.
# Local state on purpose — run once before initializing ../ with backend.hcl.
terraform {
  required_version = ">= 1.11.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {}
}

# Shared tags for bootstrap state resources.
locals {
  tags = {
    Project   = "devboard"
    ManagedBy = "terraform"
    Layer     = "bootstrap"
  }
}

# Dedicated Resource Group keeps state storage isolated from cluster destroy.
resource "azurerm_resource_group" "tfstate" {
  name     = var.resource_group_name
  location = var.location
  tags     = local.tags
}

# Storage Account with HTTPS-only, TLS 1.2+, no public blob access, versioning, and soft delete.
resource "azurerm_storage_account" "tfstate" {
  name                            = var.storage_account_name
  resource_group_name             = azurerm_resource_group.tfstate.name
  location                        = azurerm_resource_group.tfstate.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  min_tls_version                 = "TLS1_2"
  https_traffic_only_enabled      = true
  allow_nested_items_to_be_public = false
  # Adds a second layer of platform-managed encryption at rest (no extra cost).
  infrastructure_encryption_enabled = true

  # Versioning + 30-day soft delete act as an undo button for bad state writes.
  blob_properties {
    versioning_enabled = true
    delete_retention_policy {
      days = 30
    }
  }

  tags = local.tags
}

# Reads the currently signed-in Azure tenant and object ID so the caller gets blob RBAC automatically.
data "azurerm_client_config" "current" {}

# Private blob container storing devboard/aks/terraform.tfstate.
resource "azurerm_storage_container" "tfstate" {
  name                  = var.container_name
  storage_account_id    = azurerm_storage_account.tfstate.id
  container_access_type = "private"
}

# Required for `use_azuread_auth = true` in ../backend.hcl (prevents 403 AuthorizationPermissionMismatch).
resource "azurerm_role_assignment" "tfstate_contributor" {
  scope                = azurerm_storage_account.tfstate.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = data.azurerm_client_config.current.object_id
}
