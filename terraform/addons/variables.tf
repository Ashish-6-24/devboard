# --- Remote state pointer to ../ (infra layer) ---

variable "state_resource_group_name" {
  description = "Resource Group holding the Terraform state Storage Account."
  type        = string
  default     = "devboard-tfstate-rg"
}

variable "state_storage_account_name" {
  description = "Globally unique Storage Account holding the infra Terraform state."
  type        = string
}

variable "state_container_name" {
  description = "Blob container name holding the infra Terraform state."
  type        = string
  default     = "tfstate"
}

variable "state_key" {
  description = "Blob key for the infra Terraform state (from ../backend.hcl)."
  type        = string
  default     = "devboard/aks/terraform.tfstate"
}

# --- GitOps (Argo CD) ---

variable "enable_argocd" {
  description = "Install Argo CD via Helm from Terraform. Set false to install manually."
  type        = bool
  default     = true
}

variable "argocd_chart_version" {
  description = "Pinned argo-cd Helm chart version for reproducible installs."
  type        = string
  default     = "10.3.0"
}
