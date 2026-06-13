locals {
  # "East US" → "eastus"  |  "West Europe" → "westeurope"
  location_short = lower(replace(var.location, " ", ""))

  # Base prefix used by every resource: customername-locationshort
  # e.g. acme-eastus
  prefix = "${var.customer_name}-${local.location_short}"

  tags = {
    customer    = var.customer_name
    environment = var.environment
    location    = var.location
    managed_by  = "terraform"
  }
}

# ── Resource Group ────────────────────────────────────────────
# Pattern: customername-locationshort-rg   e.g. acme-eastus-rg
resource "azurerm_resource_group" "main" {
  name     = "${local.prefix}-rg"
  location = var.location
  tags     = local.tags
}

# ── Network ───────────────────────────────────────────────────
module "network" {
  source = "./modules/network"

  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  prefix              = local.prefix
  tags                = local.tags
}

# ── Storage (images + script blobs) ──────────────────────────
module "storage" {
  source = "./modules/storage"

  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  prefix              = local.prefix
  tags                = local.tags
}

# ── MongoDB (CosmosDB for MongoDB API) ────────────────────────
module "mongodb" {
  source = "./modules/mongodb"

  resource_group_name   = azurerm_resource_group.main.name
  location              = azurerm_resource_group.main.location
  prefix                = local.prefix
  tags                  = local.tags
  database_name         = var.mongodb_database_name
  throughput            = var.mongodb_throughput
}

# ── Backend VM (runs Docker Compose) ─────────────────────────
module "vm" {
  source = "./modules/vm"

  resource_group_name    = azurerm_resource_group.main.name
  location               = azurerm_resource_group.main.location
  prefix                 = local.prefix
  tags                   = local.tags
  vm_size                = var.vm_size
  os_disk_size_gb        = var.os_disk_size_gb
  admin_username         = var.admin_username
  ssh_public_key_path    = var.ssh_public_key_path
  ssh_private_key_path   = var.ssh_private_key_path
  subnet_id              = module.network.app_subnet_id
  public_ip_id           = module.network.public_ip_id
  backup_login_object_id = var.backup_login_object_id

  # Passed to .env on the VM so docker-compose containers can read them
  storage_account_name     = module.storage.account_name
  storage_account_key      = module.storage.account_key
  storage_images_container = module.storage.images_container_name
  mongodb_connection_string = module.mongodb.connection_string
}

# Grant the VM's managed identity read/write access to image blobs
resource "azurerm_role_assignment" "vm_storage_blob" {
  scope                = module.storage.account_id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = module.vm.identity_principal_id
}

# ── Azure Static Web App (frontend) ───────────────────────────
module "static_web_app" {
  source = "./modules/static_web_app"

  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  prefix              = local.prefix
  tags                = local.tags
  sku_tier            = var.static_web_app_sku
  backend_api_url     = "http://${module.network.public_ip_address}"
}
