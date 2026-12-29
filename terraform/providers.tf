# Primary Azure provider (uses your active `az login` or CI OIDC credentials).
provider "azurerm" {
  features {
    # Purge soft-deleted Key Vault on destroy so dev re-applies don't hit name conflicts.
    key_vault {
      purge_soft_delete_on_destroy = true
    }
  }
}

# Reads the currently signed-in Azure tenant and object ID (for Key Vault RBAC).
data "azurerm_client_config" "current" {}

# Fetches the caller's current public IP only when api_server_authorized_ip_ranges is empty.
data "http" "myip" {
  count = length(var.api_server_authorized_ip_ranges) == 0 ? 1 : 0
  url   = "https://ipv4.icanhazip.com"
}

# Shared network CIDRs and resource tags reused across all Azure resources.
locals {
  vnet_cidr       = "10.0.0.0/16"
  aks_subnet_cidr = "10.0.0.0/22"

  tags = {
    Project   = "devboard"
    ManagedBy = "terraform"
    Cluster   = var.cluster_name
  }
}
