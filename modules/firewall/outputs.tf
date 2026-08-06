output "id" {
  description = "Azure Firewall resource ID."
  value       = azurerm_firewall.this.id
}

output "policy_id" {
  description = "Firewall Policy resource ID."
  value       = azurerm_firewall_policy.this.id
}

output "private_ip_address" {
  description = "Azure Firewall private IP used by AVNM routing rules."
  value       = azurerm_firewall.this.ip_configuration[0].private_ip_address
}

output "public_ip_address" {
  description = "Azure Firewall data-plane public IP address."
  value       = azurerm_public_ip.data.ip_address
}
