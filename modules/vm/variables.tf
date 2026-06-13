variable "resource_group_name"    { type = string }
variable "location"               { type = string }
variable "prefix"                 { type = string }
variable "tags"                   { type = map(string) }
variable "vm_size"                { type = string }
variable "os_disk_size_gb"        { type = number }
variable "admin_username"         { type = string }
variable "ssh_public_key_path"    { type = string }
variable "ssh_private_key_path"   { type = string; sensitive = true }
variable "subnet_id"              { type = string }
variable "public_ip_id"           { type = string }
variable "backup_login_object_id" { type = string }

# Credentials injected into .env on the VM
variable "storage_account_name"      { type = string }
variable "storage_account_key"       { type = string; sensitive = true }
variable "storage_images_container"  { type = string }
variable "mongodb_connection_string" { type = string; sensitive = true }
