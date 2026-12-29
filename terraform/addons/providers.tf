provider "azurerm" {
  features {}
}

# Reads cluster_name and resource_group_name from the ../ infra state.
data "terraform_remote_state" "infra" {
  backend = "azurerm"
  config = {
    resource_group_name  = var.state_resource_group_name
    storage_account_name = var.state_storage_account_name
    container_name       = var.state_container_name
    key                  = var.state_key
    use_azuread_auth     = true
  }
}

# Fetches kube_config from the already-existing AKS cluster (keeps client keys out of root outputs).
data "azurerm_kubernetes_cluster" "aks" {
  name                = data.terraform_remote_state.infra.outputs.cluster_name
  resource_group_name = data.terraform_remote_state.infra.outputs.resource_group_name
}

provider "helm" {
  kubernetes = {
    host                   = data.azurerm_kubernetes_cluster.aks.kube_config[0].host
    client_certificate     = base64decode(data.azurerm_kubernetes_cluster.aks.kube_config[0].client_certificate)
    client_key             = base64decode(data.azurerm_kubernetes_cluster.aks.kube_config[0].client_key)
    cluster_ca_certificate = base64decode(data.azurerm_kubernetes_cluster.aks.kube_config[0].cluster_ca_certificate)
  }
}
