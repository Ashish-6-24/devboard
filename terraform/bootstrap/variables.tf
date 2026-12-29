# Azure region for the state storage account (keep same as ../terraform.tfvars).
variable "location" {
  description = "Azure region for the Terraform state Storage Account."
  type        = string
  default     = "westus2"
}

# Separate Resource Group so destroying the AKS cluster never deletes your state.
variable "resource_group_name" {
  description = "Resource Group holding the Terraform state Storage Account."
  type        = string
  default     = "devboard-tfstate-rg"
}

# Must be globally unique across all of Azure (3-24 lowercase letters and digits only).
variable "storage_account_name" {
  description = "Globally unique Storage Account name (3-24 lowercase letters/digits, no hyphens)."
  type        = string
  default     = "devboardtfstate01"
}

# Private container inside the Storage Account that holds state blobs.
variable "container_name" {
  description = "Private Blob container name for Terraform state."
  type        = string
  default     = "tfstate"
}
