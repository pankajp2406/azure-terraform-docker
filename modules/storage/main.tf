# ─────────────────────────────────────────────────────────────
# Storage module: one account with two containers
#   - images   → user-uploaded images
#   - scripts  → docker-compose setup blobs (optional backup)
# ─────────────────────────────────────────────────────────────

resource "random_string" "suffix" {
  length  = 6
  upper   = false
  special = false
}

resource "azurerm_storage_account" "app" {
  # Name: 3-24 chars, lowercase alphanumeric
  name                     = "st${replace(var.prefix, "-", "")}${random_string.suffix.result}"
  resource_group_name      = var.resource_group_name
  location                 = var.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  account_kind             = "StorageV2"

  # Security
  allow_nested_items_to_be_public   = false
  min_tls_version                   = "TLS1_2"
  enable_https_traffic_only         = true
  shared_access_key_enabled         = true

  blob_properties {
    versioning_enabled = true

    delete_retention_policy {
      days = 30
    }

    container_delete_retention_policy {
      days = 7
    }
  }

  tags = var.tags
}

resource "azurerm_storage_container" "images" {
  name                  = var.images_container_name
  storage_account_name  = azurerm_storage_account.app.name
  container_access_type = "private"
}

resource "azurerm_storage_container" "scripts" {
  name                  = var.scripts_container_name
  storage_account_name  = azurerm_storage_account.app.name
  container_access_type = "private"
}

# Upload docker-compose config files to blob for reference / re-deployment
resource "azurerm_storage_blob" "docker_compose" {
  name                   = "docker-setup/docker-compose.yml"
  storage_account_name   = azurerm_storage_account.app.name
  storage_container_name = azurerm_storage_container.scripts.name
  type                   = "Block"
  source                 = "${path.root}/docker-setup/docker-compose.yml"
}

resource "azurerm_storage_blob" "fluent_bit_conf" {
  name                   = "docker-setup/fluent-bit/fluent-bit.conf"
  storage_account_name   = azurerm_storage_account.app.name
  storage_container_name = azurerm_storage_container.scripts.name
  type                   = "Block"
  source                 = "${path.root}/docker-setup/fluent-bit/fluent-bit.conf"
}

resource "azurerm_storage_blob" "fluent_bit_parsers" {
  name                   = "docker-setup/fluent-bit/parsers.conf"
  storage_account_name   = azurerm_storage_account.app.name
  storage_container_name = azurerm_storage_container.scripts.name
  type                   = "Block"
  source                 = "${path.root}/docker-setup/fluent-bit/parsers.conf"
}

resource "azurerm_storage_blob" "prometheus_conf" {
  name                   = "docker-setup/prometheus/prometheus.yml"
  storage_account_name   = azurerm_storage_account.app.name
  storage_container_name = azurerm_storage_container.scripts.name
  type                   = "Block"
  source                 = "${path.root}/docker-setup/prometheus/prometheus.yml"
}
