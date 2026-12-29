# Azure Kubernetes Service cluster with OIDC + Workload Identity enabled.
# Note: AKS ships the `managed-csi` Azure Disk StorageClass as default — no storage.tf needed.
resource "azurerm_kubernetes_cluster" "aks" {
  name                = var.cluster_name
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
  dns_prefix          = var.cluster_name
  kubernetes_version  = var.kubernetes_version

  # Required for passwordless pod authentication to Azure Key Vault (Workload Identity).
  oidc_issuer_enabled       = true
  workload_identity_enabled = true

  # Explicitly enable Kubernetes RBAC and Azure Policy add-on.
  role_based_access_control_enabled = true
  azure_policy_enabled              = true

  # Restricts AKS API server access to explicit CIDRs or falls back to the caller's current public IP.
  api_server_access_profile {
    authorized_ip_ranges = length(var.api_server_authorized_ip_ranges) > 0 ? var.api_server_authorized_ip_ranges : ["${chomp(data.http.myip[0].response_body)}/32"]
  }

  # Required by newer azurerm schemas when managing node pools explicitly via default_node_pool.
  node_provisioning_profile {
    mode = "Manual"
  }

  # Primary autoscaling node pool placed inside the private VNet subnet.
  default_node_pool {
    name                 = "default"
    vm_size              = var.node_vm_size
    os_disk_size_gb      = var.node_disk_size_gb
    vnet_subnet_id       = azurerm_subnet.aks.id
    auto_scaling_enabled = true
    min_count            = var.node_min_count
    max_count            = var.node_max_count
  }

  # Managed identity used by the AKS control plane to manage Azure load balancers and disks.
  identity {
    type = "SystemAssigned"
  }

  # Azure CNI Overlay avoids exhausting VNet IPs; Azure network policy enables NetworkPolicy enforcement.
  network_profile {
    network_plugin      = "azure"
    network_plugin_mode = "overlay"
    network_policy      = "azure"
    load_balancer_sku   = "standard"
    service_cidr        = "10.2.0.0/16"
    dns_service_ip      = "10.2.0.10"
  }

  tags = local.tags
}
