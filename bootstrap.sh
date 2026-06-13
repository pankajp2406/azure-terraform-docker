#!/bin/bash
# ─────────────────────────────────────────────────────────────
# bootstrap.sh — Run ONCE before terraform init
#
# Creates the Azure Storage Account used to store Terraform state.
# After this script, copy the printed storage_account_name
# into backend.tf and then run: terraform init
# ─────────────────────────────────────────────────────────────
set -euo pipefail

LOCATION="eastus"
RG_NAME="rg-tfstate"
# Storage account names: 3-24 chars, lowercase alphanumeric only
SUFFIX=$(cat /dev/urandom | tr -dc 'a-z0-9' | head -c 8)
SA_NAME="stterraformstate${SUFFIX}"
CONTAINER_NAME="tfstate"

echo "===> Logging into Azure (skip if already logged in)"
az account show > /dev/null 2>&1 || az login

echo "===> Creating resource group: $RG_NAME in $LOCATION"
az group create \
  --name "$RG_NAME" \
  --location "$LOCATION" \
  --output table

echo "===> Creating storage account: $SA_NAME"
az storage account create \
  --name "$SA_NAME" \
  --resource-group "$RG_NAME" \
  --location "$LOCATION" \
  --sku Standard_LRS \
  --kind StorageV2 \
  --allow-blob-public-access false \
  --min-tls-version TLS1_2 \
  --output table

echo "===> Enabling versioning and soft-delete for state protection"
az storage account blob-service-properties update \
  --account-name "$SA_NAME" \
  --resource-group "$RG_NAME" \
  --enable-versioning true \
  --enable-delete-retention true \
  --delete-retention-days 30 \
  --output table

echo "===> Creating tfstate container"
az storage container create \
  --name "$CONTAINER_NAME" \
  --account-name "$SA_NAME" \
  --auth-mode login \
  --output table

echo ""
echo "════════════════════════════════════════════════════════"
echo "  Bootstrap complete! Update backend.tf with:"
echo ""
echo "  resource_group_name  = \"$RG_NAME\""
echo "  storage_account_name = \"$SA_NAME\""
echo "  container_name       = \"$CONTAINER_NAME\""
echo "  key                  = \"production.tfstate\""
echo "════════════════════════════════════════════════════════"
echo ""
echo "Then run: terraform init"
