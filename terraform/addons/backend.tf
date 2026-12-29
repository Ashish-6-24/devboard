# Remote state in Azure Blob Storage (separate key from ../ so add-ons stay decoupled from infra).
terraform {
  backend "azurerm" {}
}
