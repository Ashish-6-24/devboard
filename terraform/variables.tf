# --- Azure location & naming ---

variable "location" {
  description = "Azure region for all resources (e.g., westus2, eastus, centralindia)."
  type        = string
  default     = "westus2"
}

variable "resource_group_name" {
  description = "Resource group holding the VNet, AKS cluster, Key Vault, and Workload Identity."
  type        = string
  default     = "devboard-aks-rg"
}

variable "cluster_name" {
  description = "AKS cluster name (also used as prefix for related Azure resources)."
  type        = string
  default     = "devboard-aks"
}

# --- AKS cluster & node pool sizing ---

variable "kubernetes_version" {
  description = "AKS control plane version. Leave null to use Azure's current default GA version, or pin using `az aks get-versions`."
  type        = string
  default     = null
}

variable "node_vm_size" {
  description = "VM size for AKS system/worker nodes (Standard_D2s_v5 = 2 vCPU / 8 GiB RAM)."
  type        = string
  default     = "Standard_D2s_v5"
}

variable "node_min_count" {
  description = "Minimum number of AKS nodes for autoscaling."
  type        = number
  default     = 1

  validation {
    condition     = var.node_min_count >= 1
    error_message = "node_min_count must be at least 1."
  }
}

variable "node_max_count" {
  description = "Maximum number of AKS nodes for autoscaling."
  type        = number
  default     = 3

  validation {
    condition     = var.node_max_count >= var.node_min_count
    error_message = "node_max_count must be greater than or equal to node_min_count."
  }
}

variable "node_disk_size_gb" {
  description = "OS disk size per node (GiB). 40 GiB leaves room for app images, Argo CD, and Ollama."
  type        = number
  default     = 40
}

# --- Network security ---

variable "api_server_authorized_ip_ranges" {
  description = "Optional CIDR list allowed to reach the AKS API server (e.g. [\"YOUR_IP/32\"]). When empty, dynamically restricts access to the caller's current public IP via data.http.myip."
  type        = list(string)
  default     = []
}

# --- Secrets (Azure Key Vault) ---

variable "key_vault_name" {
  description = "Globally unique Azure Key Vault name (3-24 chars, alphanumeric and hyphens only)."
  type        = string
  default     = "devboard-keyvault"
}

variable "create_key_vault" {
  description = "Create a new Key Vault (default true). Set false locally to reuse an existing Key Vault."
  type        = bool
  default     = true
}

variable "key_vault_resource_group_name" {
  description = "Resource group of the existing Key Vault (used only when create_key_vault = false)."
  type        = string
  default     = ""
}

variable "postgres_secret_name" {
  description = "Key Vault secret name (no slashes allowed). Must match k8s/ and helm/devboard/values.yaml."
  type        = string
  default     = "devboard-postgres"
}
