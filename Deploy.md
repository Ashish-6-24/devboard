# Deploy DevBoard on Azure AKS

This guide covers **local dev** (Docker Compose) and **Azure AKS deployment** (Terraform + Argo CD + Helm + Azure Key Vault + DuckDNS HTTPS).

## Prerequisites

- Azure CLI (`az login`), Terraform `>= 1.11`, `kubectl`, `helm`, `jq`, `openssl`
- Docker Desktop / Engine (for local builds & Compose)
- A globally unique **Storage Account name** (3–24 lowercase alphanumeric) and **Key Vault name** (3–24 alphanumeric/hyphens)
- Optional: DuckDNS subdomain `ashish-devboard.duckdns.org` for trusted HTTPS

---

## 1. Local Development (Docker Compose)

```bash
cp .env.example .env
docker compose up --build

# Optional: include Ollama + ai-service
docker compose --profile ai up --build
```

- Frontend: `http://localhost:4173`
- Backend API: `http://localhost:8081/health`
- Postgres: `localhost:5432` (initialized from `helm/devboard/files/01_schema.sql` and `02_seed.sql`)

---

## 2. Bootstrap Terraform Remote State (Azure Storage)

Run once with local state to create the private Blob container for Terraform state:

```bash
cd terraform/bootstrap
terraform init
terraform apply -var="storage_account_name=<your-unique-storage-account>"
terraform output -raw backend_hcl > ../backend.hcl
```

---

## 3. Provision AKS, VNet, Key Vault, Workload Identity & Argo CD

Edit `terraform/terraform.tfvars` first (`key_vault_name`, `location`, and optionally `api_server_authorized_ip_ranges` with your IP `/32`), then:

```bash
cd terraform
terraform init -backend-config=backend.hcl
terraform apply
```

Connect `kubectl` and read the generated outputs:

```bash
$(terraform output -raw configure_kubectl)
terraform output key_vault_uri
terraform output external_secrets_client_id
```

---

## 4. Populate the Postgres Secret in Azure Key Vault

Run the generated command from Terraform outputs (keeps passwords out of `.tfstate` and Git):

```bash
terraform output -raw set_postgres_secret
# Run the printed `az keyvault secret set ...` command
```

Update `gitops/external-secrets/cluster-secret-store.yaml` with your `key_vault_uri`, and update `gitops/cert-manager/clusterissuers.yaml` with your email. Commit and push to `main`.

---

## 5. Install Envoy Gateway & Bootstrap Argo CD

Install Envoy Gateway **before** `cert-manager` (cert-manager checks Gateway API CRDs only at startup):

```bash
helm install eg oci://docker.io/envoyproxy/gateway-helm \
  --namespace envoy-gateway-system --create-namespace
kubectl apply -f gitops/gateway/gatewayclass.yaml
```

Access the Argo CD UI via `port-forward` (keeps `server.insecure: true` off the public internet):

```bash
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d; echo
kubectl -n argocd port-forward svc/argocd-server 8443:80
```

Apply the platform operators and the **Helm** DevBoard stack:

```bash
kubectl apply -f gitops/argocd/platform.yaml
kubectl apply -f gitops/argocd/devboard-helm.yaml
```

*(Apply `devboard-raw.yaml` instead only if you want raw `k8s/` manifests in namespace `devboard` — do not run both stacks on a small cluster.)*

---

## 6. Enable HTTPS with DuckDNS + Let's Encrypt

1. Get the Gateway Public IP:
   ```bash
   kubectl -n devboard-helm get gateway devboard-gateway
   ```
2. Point `ashish-devboard.duckdns.org` to that Public IP in DuckDNS.
3. In `helm/devboard/values.yaml`, set:
   - `gateway.tls.enabled: true`
   - `certManager.createIssuer: true`
   - `certManager.server: https://acme-staging-v02.api.letsencrypt.org/directory` *(staging first to avoid DuckDNS rate limits)*
   - *(Optional)* `certManager.email: "<your-email>"` *(can be left blank `""`)*
4. Commit and push to `main` — Argo CD auto-syncs and requests a staging cert.
5. Once `kubectl -n devboard-helm get certificate` shows `Ready=True`, switch `certManager.server` to `https://acme-v02.api.letsencrypt.org/directory` (prod) and push.

---

## 7. Security & Validation Checks

```bash
trivy fs --scanners vuln,misconfig,secret --skip-dirs node_modules,.git --ignorefile .trivyignore.yaml .
terraform -chdir=terraform validate
```

---

## 8. Teardown Order (Destroy Bootstrap Last)

```bash
kubectl delete -f gitops/argocd/devboard-helm.yaml
kubectl delete -f gitops/argocd/platform.yaml
cd terraform && terraform destroy
cd bootstrap && terraform destroy
```
