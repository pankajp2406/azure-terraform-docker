output "vm_id"                { value = azurerm_linux_virtual_machine.vm.id }
output "vm_name"              { value = azurerm_linux_virtual_machine.vm.name }
output "private_ip_address"   { value = azurerm_network_interface.vm.private_ip_address }
output "identity_principal_id" {
  value = azurerm_linux_virtual_machine.vm.identity[0].principal_id
}
