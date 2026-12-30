# Creates a new Key Vault by default (create_key_vault = true), or reuses an existing one when false.
# Secret values are set out-of-band via `az keyvault secret set` so passwords never enter .tfstate.
resource "azurerm_key_vault" "this" {
  count = var.create_key_vault ? 1 : 0

  name                       = var.key_vault_name
  location                   = azurerm_resource_group.this.location
  resource_group_name        = azurerm_resource_group.this.name
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "standard"
  rbac_authorization_enabled = true

  # Short retention for dev/learning clusters; enable purge protection in production.
  soft_delete_retention_days = 7
  purge_protection_enabled   = false

  tags = local.tags
}

data "azurerm_key_vault" "existing" {
  count = var.create_key_vault ? 0 : 1

  name                = var.key_vault_name
  resource_group_name = var.key_vault_resource_group_name
}

locals {
  key_vault_id   = var.create_key_vault ? azurerm_key_vault.this[0].id : data.azurerm_key_vault.existing[0].id
  key_vault_name = var.create_key_vault ? azurerm_key_vault.this[0].name : data.azurerm_key_vault.existing[0].name
  key_vault_uri  = var.create_key_vault ? azurerm_key_vault.this[0].vault_uri : data.azurerm_key_vault.existing[0].vault_uri
}

# Grants the Terraform caller permission to populate the secret out-of-band after apply.
resource "azurerm_role_assignment" "caller_kv_officer" {
  count = var.create_key_vault ? 1 : 0

  scope                = local.key_vault_id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = data.azurerm_client_config.current.object_id
}
