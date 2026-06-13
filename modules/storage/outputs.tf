output "account_name"           { value = azurerm_storage_account.app.name }
output "account_id"             { value = azurerm_storage_account.app.id }
output "account_key"            { value = azurerm_storage_account.app.primary_access_key; sensitive = true }
output "images_container_name"  { value = azurerm_storage_container.images.name }
output "scripts_container_name" { value = azurerm_storage_container.scripts.name }
output "primary_blob_endpoint"  { value = azurerm_storage_account.app.primary_blob_endpoint }
