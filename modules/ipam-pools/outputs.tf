output "root_pool_id" {
  description = "Root IPAM pool resource ID."
  value       = azapi_resource.root.id
}

output "hub_pool_id" {
  description = "Hub child pool resource ID."
  value       = azapi_resource.hub.id
}

output "workload_pool_id" {
  description = "Workload child pool resource ID."
  value       = azapi_resource.workload.id
}
