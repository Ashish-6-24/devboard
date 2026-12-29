# Pin Terraform CLI and provider major versions so builds stay reproducible.
terraform {
  required_version = ">= 1.11.0"

  required_providers {
    # Manages Azure Resource Group, VNet, AKS, Key Vault, and Workload Identity.
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }

    # Installs Argo CD onto the AKS cluster using Helm 3.x attribute syntax.
    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.0"
    }

    # Looks up the caller's current public IP dynamically for AKS API allowlisting.
    http = {
      source  = "hashicorp/http"
      version = "~> 3.4"
    }
  }
}
