# Pin Terraform CLI and provider major versions so builds stay reproducible.
terraform {
  required_version = ">= 1.11.0"

  required_providers {
    # Reads the AKS cluster created by ../ so kube_config is already known at plan time.
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }

    # Installs Argo CD onto the existing AKS cluster using Helm 3.x attribute syntax.
    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.0"
    }
  }
}
