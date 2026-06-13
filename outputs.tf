output "resource_group_name" {
  description = "Main resource group  (pattern: customername-locationshort-rg)"
  value       = azurerm_resource_group.main.name
}

output "naming_prefix" {
  description = "Prefix used for all resources  (pattern: customername-locationshort)"
  value       = local.prefix
}

# ── VM ────────────────────────────────────────────────────────
output "vm_public_ip" {
  description = "Public IP of the backend VM — use for SSH and direct API calls"
  value       = module.network.public_ip_address
}

output "vm_ssh_command" {
  description = "SSH command to connect to the VM"
  value       = "ssh -i ssh-keys/id_rsa ${var.admin_username}@${module.network.public_ip_address}"
}

output "docker_compose_dir" {
  description = "Directory on the VM where docker-compose files are deployed"
  value       = "/opt/docker-setup"
}

# ── Storage ───────────────────────────────────────────────────
output "storage_account_name" {
  description = "Azure Storage Account for image blobs"
  value       = module.storage.account_name
}

output "storage_images_container" {
  description = "Blob container for storing images"
  value       = module.storage.images_container_name
}

# ── MongoDB ───────────────────────────────────────────────────
output "mongodb_connection_string" {
  description = "CosmosDB MongoDB connection string"
  value       = module.mongodb.connection_string
  sensitive   = true
}

output "mongodb_database_name" {
  description = "MongoDB database name"
  value       = module.mongodb.database_name
}

# ── Static Web App ────────────────────────────────────────────
output "static_web_app_url" {
  description = "Public URL of the Azure Static Web App (frontend)"
  value       = module.static_web_app.url
}

output "static_web_app_api_key" {
  description = "Deployment token for the Static Web App (use in CI/CD)"
  value       = module.static_web_app.api_key
  sensitive   = true
}
