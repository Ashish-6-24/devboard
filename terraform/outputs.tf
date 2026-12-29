# --- Cluster & networking outputs ---

output "cluster_name" {
  description = "AKS cluster name"
  value       = azurerm_kubernetes_cluster.aks.name
}

output "resource_group_name" {
  description = "Azure Resource Group containing the AKS cluster"
  value       = azurerm_resource_group.this.name
}

output "oidc_issuer_url" {
  description = "AKS OIDC issuer URL used by Workload Identity"
  value       = azurerm_kubernetes_cluster.aks.oidc_issuer_url
}

# --- Key Vault & Workload Identity outputs ---

output "key_vault_name" {
  description = "Azure Key Vault name"
  value       = azurerm_key_vault.this.name
}

output "key_vault_uri" {
  description = "Paste into gitops/external-secrets/cluster-secret-store.yaml (spec.provider.azurekv.vaultUrl)"
  value       = azurerm_key_vault.this.vault_uri
}

output "external_secrets_client_id" {
  description = "Client ID to annotate on the external-secrets ServiceAccount for Workload Identity"
  value       = azurerm_user_assigned_identity.external_secrets.client_id
}

output "postgres_secret_name" {
  description = "Key Vault secret name referenced by ExternalSecret (no slashes)"
  value       = var.postgres_secret_name
}

# --- Ready-to-run operator commands ---

output "configure_kubectl" {
  description = "Point kubectl at the new AKS cluster"
  value       = "az aks get-credentials --resource-group ${azurerm_resource_group.this.name} --name ${azurerm_kubernetes_cluster.aks.name}"
}

output "argocd_initial_password" {
  description = "Read Argo CD's generated admin password"
  value       = "kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d"
}

output "set_postgres_secret" {
  description = "Create the Postgres JSON secret in Azure Key Vault out-of-band (hex avoids URL-encoding issues in DSN)."
  value       = <<-EOT
    PGPASS=$(openssl rand -hex 32)
    az keyvault secret set \
      --vault-name ${azurerm_key_vault.this.name} \
      --name ${var.postgres_secret_name} \
      --value "$(jq -nc --arg p "$PGPASS" '{username:"devboard", password:$p, dbname:"devboard"}')"
  EOT
}
