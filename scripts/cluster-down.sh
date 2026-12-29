#!/usr/bin/env bash
# Fastest safe teardown of ALL Azure DevBoard resources, followed by a zero-billing audit.
#
# Usage:
#   DRY_RUN=1 ./scripts/cluster-down.sh     # preview what would be deleted (no changes)
#   ./scripts/cluster-down.sh               # delete everything (asks to type devboard-aks)
#   KEEP_STATE=1 ./scripts/cluster-down.sh  # keep Terraform state RG (runs terraform destroy)
#   YES=1 ./scripts/cluster-down.sh         # skip confirmation prompt
set -euo pipefail
cd "$(dirname "$0")/.."

RG="${RG:-devboard-aks-rg}"
CLUSTER="${CLUSTER:-devboard-aks}"
LOCATION="${LOCATION:-westus2}"
KEY_VAULT="${KEY_VAULT:-devboard-keyvault}"
STATE_RG="${STATE_RG:-devboard-tfstate-rg}"
KEEP_STATE="${KEEP_STATE:-0}"
DRY_RUN="${DRY_RUN:-0}"
YES="${YES:-0}"
WAIT_SECONDS="${WAIT_SECONDS:-900}"

say()  { printf '\n\033[1;36m▶ %s\033[0m\n' "$*"; }
ok()   { printf '\033[1;32m  ✓ %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m  ! %s\033[0m\n' "$*"; }
die()  { printf '\033[1;31m  ✗ %s\033[0m\n' "$*" >&2; exit 1; }

command -v az >/dev/null 2>&1 || die "missing tool: az"
[ "$KEEP_STATE" = 1 ] && { command -v terraform >/dev/null 2>&1 || die "missing tool: terraform (required for KEEP_STATE=1)"; }

if [ "$DRY_RUN" != 1 ]; then
  az account show >/dev/null 2>&1 || die "not logged in to Azure — run: az login"
  SUB="$(az account show --query id -o tsv)"
else
  SUB="$(az account show --query id -o tsv 2>/dev/null || echo 'unknown')"
fi

# Read state RG from terraform/backend.hcl if present.
if [ -f terraform/backend.hcl ]; then
  hcl_rg="$(sed -nE 's/^[[:space:]]*resource_group_name[[:space:]]*=[[:space:]]*"([^"]+)".*/\1/p' terraform/backend.hcl | head -n1)"
  [ -n "$hcl_rg" ] && STATE_RG="$hcl_rg"
fi

# --- Confirm ------------------------------------------------------------------
say "Target: AKS '${CLUSTER}', RG '${RG}' (subscription ${SUB})"
if [ "$KEEP_STATE" = 1 ]; then
  echo "    Mode: KEEP_STATE=1 — runs terraform destroy and keeps state RG '${STATE_RG}'."
else
  echo "    Mode: FULL FAST WIPE — deletes '${RG}' and state RG '${STATE_RG}' in parallel via Azure control plane."
fi

if [ "$DRY_RUN" != 1 ] && [ "$YES" != 1 ]; then
  [ -t 0 ] || die "not a terminal — re-run with YES=1 to confirm."
  printf '    Type the cluster name (%s) to continue: ' "$CLUSTER"
  read -r answer
  [ "$answer" = "$CLUSTER" ] || die "cancelled"
fi

# --- 1. Delete resources ------------------------------------------------------
if [ "$KEEP_STATE" = 1 ]; then
  # Keeping state RG: use terraform destroy so remote state stays accurate (0 resources).
  if [ "$DRY_RUN" = 1 ]; then
    printf '  [dry-run] terraform -chdir=terraform destroy -auto-approve -input=false\n'
    printf '  [dry-run] az group delete --name %s --yes (fallback if still exists)\n' "$RG"
  else
    if [ -f terraform/backend.hcl ]; then
      say "Running terraform destroy (keeps state RG '${STATE_RG}' in sync)"
      terraform -chdir=terraform init -input=false -reconfigure -backend-config=backend.hcl >/dev/null 2>&1 || true
      if terraform -chdir=terraform state list 2>/dev/null | grep -qxF 'helm_release.argocd[0]'; then
        terraform -chdir=terraform state rm 'helm_release.argocd[0]' >/dev/null
        ok "removed helm_release.argocd[0] from state (avoids Argo CD finalizer hang)"
      fi
      terraform -chdir=terraform destroy -auto-approve -input=false || warn "terraform destroy returned non-zero; falling back to RG delete"
    fi
    if [ "$(az group exists --name "$RG")" = "true" ]; then
      warn "RG '${RG}' still exists — deleting directly"
      az group delete --name "$RG" --yes --no-wait
    fi
  fi
else
  # Full wipe: skip slow terraform init/destroy and kubectl loops because the state RG is deleted too.
  say "Triggering parallel Azure control-plane deletes"
  for g in "$RG" "$STATE_RG"; do
    if [ "$DRY_RUN" = 1 ]; then
      printf '  [dry-run] az group delete --name %s --yes --no-wait\n' "$g"
    elif [ "$(az group exists --name "$g")" = "true" ]; then
      az group delete --name "$g" --yes --no-wait
      ok "delete started for RG '${g}'"
    else
      ok "RG '${g}' already gone"
    fi
  done
fi

# --- 2. Wait until ALL targeted RGs are completely gone -----------------------
TARGET_RGS=("$RG")
[ "$KEEP_STATE" = 1 ] || TARGET_RGS+=("$STATE_RG")

if [ "$DRY_RUN" != 1 ]; then
  say "Waiting for Azure deletions to finish (timeout: ${WAIT_SECONDS}s)"
  waited=0
  while :; do
    remaining=()
    for g in "${TARGET_RGS[@]}"; do
      [ "$(az group exists --name "$g")" = "true" ] && remaining+=("$g")
    done
    [ "${#remaining[@]}" -eq 0 ] && break
    [ "$waited" -ge "$WAIT_SECONDS" ] && die "timed out waiting for RGs to delete: ${remaining[*]}"
    printf '  ...still deleting: %s (%ds)\n' "${remaining[*]}" "$waited"
    sleep 10
    waited=$((waited + 10))
  done
  ok "all target resource groups deleted in ~${waited}s"

  # Remove local backend/plan files only after state RG is confirmed gone.
  if [ "$KEEP_STATE" != 1 ]; then
    rm -f terraform/backend.hcl terraform/tfplan
    ok "removed local terraform/backend.hcl and terraform/tfplan"
  else
    rm -f terraform/tfplan
  fi

  # Purge soft-deleted Key Vault (no surprise name conflict or lingering vault).
  if az keyvault show-deleted --name "$KEY_VAULT" --location "$LOCATION" >/dev/null 2>&1; then
    az keyvault purge --name "$KEY_VAULT" --location "$LOCATION" >/dev/null 2>&1 \
      && ok "purged soft-deleted Key Vault '${KEY_VAULT}'" \
      || warn "could not purge soft-deleted Key Vault '${KEY_VAULT}' (check purge protection)"
  fi
else
  printf '  [dry-run] wait until deleted: %s\n' "${TARGET_RGS[*]}"
  printf '  [dry-run] az keyvault purge --name %s --location %s (if soft-deleted)\n' "$KEY_VAULT" "$LOCATION"
fi

# --- 3. Zero-billing verification audit ---------------------------------------
say "Verifying no billable DevBoard resources remain"
if [ "$DRY_RUN" = 1 ]; then
  printf '  [dry-run] would check: target RGs, MC_* node RGs, AKS clusters, unattached disks, Load Balancers, Public IPs, soft-deleted Key Vaults\n'
  say "Dry run complete — nothing was deleted"
  exit 0
fi

left=0
report() {
  local label="$1" out="$2"
  if [ -n "$out" ]; then
    warn "${label} still exist: ${out}"
    left=1
  else
    ok "no ${label} left"
  fi
}

for g in "${TARGET_RGS[@]}"; do
  [ "$(az group exists --name "$g")" = "true" ] && { warn "RG '${g}' still exists"; left=1; } || ok "RG '${g}' gone"
done

# AKS managed node RG (contains VMSS/VMs, OS disks, PVCs, Load Balancers, Public IPs).
report "AKS managed node RG (MC_*)" "$(az group list --query "[?starts_with(name, 'MC_${RG}_${CLUSTER}_')].name" -o tsv)"
report "AKS cluster '${CLUSTER}'" "$(az aks list --query "[?name=='${CLUSTER}'].name" -o tsv)"
report "unattached managed disks (matching devboard/pvc)" "$(az disk list --query "[?managedBy==null && (contains(resourceGroup, 'devboard') || contains(name, 'pvc'))].name" -o tsv)"
report "Load Balancers (matching devboard)" "$(az network lb list --query "[?contains(resourceGroup, 'devboard')].name" -o tsv)"
report "Public IPs (matching devboard)" "$(az network public-ip list --query "[?contains(resourceGroup, 'devboard')].name" -o tsv)"
report "soft-deleted Key Vault '${KEY_VAULT}'" "$(az keyvault list-deleted --query "[?name=='${KEY_VAULT}'].name" -o tsv)"

[ "$left" = 0 ] || die "some resources remain (see warnings above) — check Azure Portal Cost Management"
say "Verified: ZERO billable DevBoard resources remain in subscription ${SUB}"
