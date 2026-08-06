output "id" {
  description = "Probe VM resource ID."
  value       = azurerm_linux_virtual_machine.this.id
}

output "network_interface_id" {
  description = "Probe NIC resource ID."
  value       = azurerm_network_interface.this.id
}

output "private_ip_address" {
  description = "Probe private IP address."
  value       = azurerm_network_interface.this.private_ip_address
}
