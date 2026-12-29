terraform {
  # Partial config: storage_account_name comes from backend.hcl at init time.
  backend "azurerm" {
    use_azuread_auth = true
    use_cli          = true
  }
}
