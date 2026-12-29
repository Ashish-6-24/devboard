# terraform/bootstrap (Azure AKS)

Creates the Azure Storage Account and private Blob container that hold the main config's Terraform state.

## Why this exists

`../backend.tf` stores Terraform state in Azure Blob Storage. Something must create that Storage Account first using a small local state file.

## Run it

```bash
az login

cd terraform/bootstrap
terraform init
terraform apply -var="storage_account_name=<your-unique-name>"

# Generate backend config for the main AKS layer
terraform output -raw backend_hcl > ../backend.hcl

cd ..
terraform init -backend-config=backend.hcl
terraform apply
```

## What it enables

- **HTTPS-only & TLS 1.2+** — blocks insecure HTTP transport.
- **No public blob access** — `container_access_type = "private"`.
- **Blob versioning & 30-day soft delete** — recovery after accidental state writes/deletes.
- **Entra ID auth (`use_azuread_auth = true`)** — avoids storing Storage Account keys.

## Teardown

Run this **last**, after `terraform destroy` in `../`.
