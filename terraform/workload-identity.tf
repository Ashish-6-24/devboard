# User-assigned managed identity assumed by External Secrets Operator (no static client secrets).
resource "azurerm_user_assigned_identity" "external_secrets" {
  name                = "${var.cluster_name}-external-secrets"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
  tags                = local.tags
}

# Trusts the Kubernetes ServiceAccount `external-secrets/external-secrets` via AKS OIDC.
resource "azurerm_federated_identity_credential" "external_secrets" {
  name                      = "${var.cluster_name}-eso-fic"
  user_assigned_identity_id = azurerm_user_assigned_identity.external_secrets.id
  audience                  = ["api://AzureADTokenExchange"]
  issuer                    = azurerm_kubernetes_cluster.aks.oidc_issuer_url
  subject                   = "system:serviceaccount:external-secrets:external-secrets"
}

# Least-privilege RBAC: read-only access to secrets in this Key Vault (cannot create/delete).
resource "azurerm_role_assignment" "external_secrets_kv_reader" {
  scope                = azurerm_key_vault.this.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_user_assigned_identity.external_secrets.principal_id
}
