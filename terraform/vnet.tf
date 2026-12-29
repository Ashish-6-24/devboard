# Resource group containing all AKS, network, Key Vault, and identity resources.
resource "azurerm_resource_group" "this" {
  name     = var.resource_group_name
  location = var.location
  tags     = local.tags
}

# Virtual Network isolating AKS nodes on a dedicated private address space.
resource "azurerm_virtual_network" "this" {
  name                = "${var.cluster_name}-vnet"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
  address_space       = [local.vnet_cidr]
  tags                = local.tags
}

# Subnet dedicated to AKS worker nodes (1024 IPs for nodes + Azure CNI pods).
resource "azurerm_subnet" "aks" {
  name                 = "${var.cluster_name}-nodes"
  resource_group_name  = azurerm_resource_group.this.name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [local.aks_subnet_cidr]
}
