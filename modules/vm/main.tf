# ─────────────────────────────────────────────────────────────
# VM module
#   - Ubuntu 22.04 LTS VM with SSH-key-only login
#   - System-assigned managed identity
#   - AADSSHLoginForLinux extension (backup login via Azure AD Object ID)
#   - cloud-init: installs Docker, creates directories, writes .env
#   - null_resource: copies docker-setup/ files then starts docker-compose
# ─────────────────────────────────────────────────────────────

# ── NIC ──────────────────────────────────────────────────────
resource "azurerm_network_interface" "vm" {
  name                = "${var.prefix}-nic"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags

  ip_configuration {
    name                          = "internal"
    subnet_id                     = var.subnet_id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = var.public_ip_id
  }
}

# ── VM ───────────────────────────────────────────────────────
resource "azurerm_linux_virtual_machine" "vm" {
  name                            = "${var.prefix}-vm"
  resource_group_name             = var.resource_group_name
  location                        = var.location
  size                            = var.vm_size
  admin_username                  = var.admin_username
  disable_password_authentication = true   # SSH key only

  network_interface_ids = [azurerm_network_interface.vm.id]

  admin_ssh_key {
    username   = var.admin_username
    public_key = file(var.ssh_public_key_path)
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Premium_LRS"
    disk_size_gb         = var.os_disk_size_gb
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  # System-assigned managed identity for Azure AD SSH login + storage access
  identity {
    type = "SystemAssigned"
  }

  # cloud-init rendered with credentials
  custom_data = base64encode(templatefile("${path.module}/cloud-init.yaml.tpl", {
    admin_username            = var.admin_username
    storage_account_name      = var.storage_account_name
    storage_account_key       = var.storage_account_key
    storage_images_container  = var.storage_images_container
    mongodb_connection_string = var.mongodb_connection_string
  }))

  tags = var.tags
}

# ── AAD SSH Login extension (backup login via Object ID) ─────
# Allows: az ssh vm -n <vm-name> -g <rg> --local-user ""
resource "azurerm_virtual_machine_extension" "aad_ssh_login" {
  name                       = "AADSSHLoginForLinux"
  virtual_machine_id         = azurerm_linux_virtual_machine.vm.id
  publisher                  = "Microsoft.Azure.ActiveDirectory"
  type                       = "AADSSHLoginForLinux"
  type_handler_version       = "1.0"
  auto_upgrade_minor_version = true

  tags = var.tags
}

# Grant the specified Object ID VM Administrator Login (SSH via AAD)
resource "azurerm_role_assignment" "backup_login" {
  scope                = azurerm_linux_virtual_machine.vm.id
  role_definition_name = "Virtual Machine Administrator Login"
  principal_id         = var.backup_login_object_id
}

# ── Wait for cloud-init, copy files, start docker-compose ────
resource "null_resource" "deploy_docker_setup" {
  # Re-run if the VM is recreated
  triggers = {
    vm_id = azurerm_linux_virtual_machine.vm.id
  }

  depends_on = [
    azurerm_linux_virtual_machine.vm,
    azurerm_virtual_machine_extension.aad_ssh_login,
  ]

  connection {
    type        = "ssh"
    host        = azurerm_linux_virtual_machine.vm.public_ip_address
    user        = var.admin_username
    private_key = file(var.ssh_private_key_path)
    timeout     = "15m"
  }

  # Step 1 — wait for cloud-init to finish installing Docker
  provisioner "remote-exec" {
    inline = [
      "echo 'Waiting for cloud-init...'",
      "cloud-init status --wait || true",
      "while [ ! -f /tmp/cloud-init-done ]; do sleep 5; echo 'still waiting...'; done",
      "echo 'cloud-init complete, Docker version:'",
      "docker --version",
    ]
  }

  # Step 2 — copy the entire docker-setup directory tree to the VM
  provisioner "file" {
    source      = "${path.root}/docker-setup/"
    destination = "/opt/docker-setup"
  }

  # Step 3 — fix permissions and start docker-compose
  provisioner "remote-exec" {
    inline = [
      "sudo chown -R ${var.admin_username}:${var.admin_username} /opt/docker-setup",
      "sudo chmod +x /opt/docker-setup/logrotate/scripts/entrypoint.sh || true",
      # Generate self-signed SSL cert if not already present
      "[ -f /opt/docker-setup/nginx/ssl/cert.pem ] || sudo openssl req -x509 -nodes -newkey rsa:4096 -keyout /opt/docker-setup/nginx/ssl/key.pem -out /opt/docker-setup/nginx/ssl/cert.pem -days 365 -subj '/C=US/ST=Local/L=Local/O=Dev/CN=localhost'",
      # Build logrotate image and start all services
      "cd /opt/docker-setup && sudo docker compose build logrotate",
      "cd /opt/docker-setup && sudo docker compose up -d",
      # Enable systemd service so it restarts on VM reboot
      "sudo systemctl enable docker-compose-app",
      "echo 'Deployment complete. Running containers:'",
      "sudo docker compose -f /opt/docker-setup/docker-compose.yml ps",
    ]
  }
}
