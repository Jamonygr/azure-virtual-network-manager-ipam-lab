output "network_group_ids" {
  description = "Dynamic network group IDs."
  value = {
    managed   = azurerm_network_manager_network_group.managed.id
    workloads = azurerm_network_manager_network_group.workloads.id
  }
}

output "policy_assignment_ids" {
  description = "Dynamic membership policy assignment IDs."
  value = {
    managed   = azurerm_subscription_policy_assignment.managed_membership.id
    workloads = azurerm_subscription_policy_assignment.workload_membership.id
  }
}

output "configuration_ids" {
  description = "AVNM configuration IDs."
  value = {
    connectivity = azurerm_network_manager_connectivity_configuration.this.id
    security     = azurerm_network_manager_security_admin_configuration.baseline.id
    routing      = azurerm_network_manager_routing_configuration.firewall.id
  }
}

output "deployment_ids" {
  description = "AVNM deployment IDs."
  value = {
    connectivity = azurerm_network_manager_deployment.connectivity.id
    security     = azurerm_network_manager_deployment.security.id
    routing      = azurerm_network_manager_deployment.routing.id
  }
}
