# Remote state in Azure Blob Storage.
# Partial config on purpose: storage account names are globally unique, so the
# rest is supplied via backend.hcl at `terraform init -backend-config=backend.hcl`.
terraform {
  backend "azurerm" {}
}
