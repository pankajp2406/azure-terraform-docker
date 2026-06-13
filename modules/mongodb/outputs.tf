output "connection_string" {
  value     = azurerm_cosmosdb_account.mongo.connection_strings[0]
  sensitive = true
}

output "account_name"   { value = azurerm_cosmosdb_account.mongo.name }
output "database_name"  { value = azurerm_cosmosdb_mongo_database.db.name }
output "endpoint"       { value = azurerm_cosmosdb_account.mongo.endpoint }
