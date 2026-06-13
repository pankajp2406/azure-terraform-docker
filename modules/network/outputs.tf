output "app_subnet_id"      { value = azurerm_subnet.app.id }
output "public_ip_id"       { value = azurerm_public_ip.vm.id }
output "public_ip_address"  { value = azurerm_public_ip.vm.ip_address }
output "nsg_id"             { value = azurerm_network_security_group.vm.id }
output "vnet_id"            { value = azurerm_virtual_network.vnet.id }
