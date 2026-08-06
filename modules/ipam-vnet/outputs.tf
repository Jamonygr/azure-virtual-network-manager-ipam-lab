output "id" {
  description = "Virtual network resource ID."
  value       = azurerm_virtual_network.this.id
}

output "name" {
  description = "Virtual network name."
  value       = azurerm_virtual_network.this.name
}

output "allocated_prefix" {
  description = "CIDR allocated to the VNet by IPAM."
  value       = local.allocated_prefix
}

output "subnet_ids" {
  description = "Subnet IDs keyed by subnet name."
  value       = { for name, subnet in azurerm_subnet.this : name => subnet.id }
}

output "subnet_prefixes" {
  description = "Derived subnet prefixes keyed by subnet name."
  value       = { for name, subnet in azurerm_subnet.this : name => one(subnet.address_prefixes) }
}
