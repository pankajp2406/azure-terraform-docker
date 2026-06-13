# ─────────────────────────────────────────────────────────────
# Terraform remote state — Azure Blob Storage
#
# FIRST TIME SETUP:
#   1. Run:  bash bootstrap.sh
#   2. Copy the printed storage_account_name into this file
#   3. Run:  terraform init
# ─────────────────────────────────────────────────────────────
terraform {
  backend "azurerm" {
    resource_group_name  = "rg-tfstate"
    storage_account_name = "REPLACE_AFTER_RUNNING_BOOTSTRAP"
    container_name       = "tfstate"
    key                  = "production.tfstate"
  }
}
