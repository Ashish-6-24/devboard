# Exposes bootstrap resource names and a ready-to-use backend.hcl file.
output "resource_group_name" {
  description = "Resource Group holding the Terraform state Storage Account"
  value       = azurerm_resource_group.tfstate.name
}

output "storage_account_name" {
  description = "Storage Account holding the main config's Terraform state"
  value       = azurerm_storage_account.tfstate.name
}

output "container_name" {
  description = "Private Blob container holding the Terraform state"
  value       = azurerm_storage_container.tfstate.name
}

# Write directly to ../backend.hcl: terraform output -raw backend_hcl > ../backend.hcl
output "backend_hcl" {
  description = "Ready-to-use Azure backend config for ../"
  value       = <<-EOT
    resource_group_name  = "${azurerm_resource_group.tfstate.name}"
    storage_account_name = "${azurerm_storage_account.tfstate.name}"
    container_name       = "${azurerm_storage_container.tfstate.name}"
    key                  = "devboard/aks/terraform.tfstate"

    use_azuread_auth = true
  EOT
}
