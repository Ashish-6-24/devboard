# Azure Key Vault holding DevBoard secrets (replaces AWS Secrets Manager).
# Secret values are set out-of-band via `az keyvault secret set` so passwords never enter .tfstate.
resource "azurerm_key_vault" "this" {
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

# Grants the Terraform caller permission to populate the secret out-of-band after apply.
resource "azurerm_role_assignment" "caller_kv_officer" {
  scope                = azurerm_key_vault.this.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = data.azurerm_client_config.current.object_id
}
