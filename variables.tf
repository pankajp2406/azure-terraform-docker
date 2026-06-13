variable "location" {
  description = "Azure region for all resources"
  type        = string
  default     = "East US"
}

variable "customer_name" {
  description = "Customer name — first segment of every resource name (e.g. acme → acme-eastus-rg)"
  type        = string
}

variable "environment" {
  description = "Deployment environment: dev | staging | production"
  type        = string
  default     = "production"
}

# ── VM ────────────────────────────────────────────────────────
variable "vm_size" {
  description = "Azure VM SKU for the backend VM"
  type        = string
  default     = "Standard_B2s"
}

variable "admin_username" {
  description = "Linux admin username on the VM"
  type        = string
  default     = "azureuser"
}

variable "ssh_public_key_path" {
  description = "Path to SSH public key (placed in ssh-keys/)"
  type        = string
  default     = "./ssh-keys/id_rsa.pub"
}

variable "ssh_private_key_path" {
  description = "Path to SSH private key — used by Terraform file/remote-exec provisioners"
  type        = string
  default     = "./ssh-keys/id_rsa"
  sensitive   = true
}

variable "backup_login_object_id" {
  description = "Azure AD Object ID (user or group) granted VM Administrator Login via AAD SSH"
  type        = string
}

variable "os_disk_size_gb" {
  description = "OS disk size in GB"
  type        = number
  default     = 64
}

# ── MongoDB / CosmosDB ────────────────────────────────────────
variable "mongodb_database_name" {
  description = "Name of the MongoDB database inside CosmosDB"
  type        = string
  default     = "appdb"
}

variable "mongodb_throughput" {
  description = "Provisioned RU/s for the MongoDB database (min 400)"
  type        = number
  default     = 400
}

# ── Static Web App ────────────────────────────────────────────
variable "static_web_app_sku" {
  description = "Pricing tier for Azure Static Web App: Free | Standard"
  type        = string
  default     = "Free"
}
