# ─────────────────────────────────────────────────────────────
# MongoDB module — Azure Cosmos DB for MongoDB API
# ─────────────────────────────────────────────────────────────

resource "random_string" "suffix" {
  length  = 6
  upper   = false
  special = false
}

resource "azurerm_cosmosdb_account" "mongo" {
  name                = "${var.prefix}-cosmos-${random_string.suffix.result}"
  resource_group_name = var.resource_group_name
  location            = var.location
  offer_type          = "Standard"
  kind                = "MongoDB"

  # MongoDB API version
  mongo_server_version = "6.0"

  # Disable automatic failover for single-region dev/prod basic setup
  enable_automatic_failover = false

  capabilities {
    name = "EnableMongo"
  }

  consistency_policy {
    consistency_level       = "Session"
    max_interval_in_seconds = 5
    max_staleness_prefix    = 100
  }

  geo_location {
    location          = var.location
    failover_priority = 0
  }

  # Enforce TLS / HTTPS
  ip_range_filter = ""

  backup {
    type               = "Periodic"
    interval_in_minutes = 240
    retention_in_hours  = 8
    storage_redundancy  = "Local"
  }

  tags = var.tags
}

resource "azurerm_cosmosdb_mongo_database" "db" {
  name                = var.database_name
  resource_group_name = var.resource_group_name
  account_name        = azurerm_cosmosdb_account.mongo.name

  throughput = var.throughput
}

resource "azurerm_cosmosdb_mongo_collection" "collections" {
  for_each = toset(var.collection_names)

  name                = each.value
  resource_group_name = var.resource_group_name
  account_name        = azurerm_cosmosdb_account.mongo.name
  database_name       = azurerm_cosmosdb_mongo_database.db.name

  index {
    keys   = ["_id"]
    unique = true
  }
}
