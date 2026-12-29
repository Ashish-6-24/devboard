# Default AKS environment settings (edit for your region and globally unique names).
location            = "westus2"
resource_group_name = "devboard-aks-rg"
cluster_name        = "devboard-aks"

# Leave null for Azure's default GA version, or pin e.g. "1.32" from `az aks get-versions`.
kubernetes_version = null

# Node sizing for DevBoard + Argo CD + cert-manager + ESO (max_count=4 leaves room for Ollama/observability).
node_vm_size      = "Standard_D2s_v3"
node_min_count    = 1
node_max_count    = 4
node_disk_size_gb = 64

# set your own IP CIDR (e.g. ["x.x.x.x/32"]) to restrict AKS API server access.
api_server_authorized_ip_ranges = []

key_vault_name       = "devboard-keyvault"
postgres_secret_name = "devboard-postgres"
