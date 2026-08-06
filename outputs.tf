output "network_manager_id" {
  description = "Azure Virtual Network Manager resource ID."
  value       = azurerm_network_manager.this.id
}

output "ipam_pool_ids" {
  description = "IPAM root and child pool resource IDs."
  value = {
    root     = module.ipam.root_pool_id
    hub      = module.ipam.hub_pool_id
    workload = module.ipam.workload_pool_id
  }
}

output "allocated_vnet_prefixes" {
  description = "CIDR prefixes allocated by IPAM."
  value = {
    hub       = module.hub_vnet.allocated_prefix
    workloads = { for name, vnet in module.workload_vnet : name => vnet.allocated_prefix }
  }
}

output "virtual_network_ids" {
  description = "Hub and workload VNet IDs."
  value = {
    hub       = module.hub_vnet.id
    workloads = { for name, vnet in module.workload_vnet : name => vnet.id }
  }
}

output "network_group_ids" {
  description = "Dynamic AVNM network group IDs."
  value       = module.avnm_configuration.network_group_ids
}

output "configuration_ids" {
  description = "AVNM connectivity, security, and routing configuration IDs."
  value       = module.avnm_configuration.configuration_ids
}

output "deployment_ids" {
  description = "AVNM regional deployment IDs."
  value       = module.avnm_configuration.deployment_ids
}

output "firewall" {
  description = "Azure Firewall addresses and resource ID."
  value = {
    id                 = module.firewall.id
    private_ip_address = module.firewall.private_ip_address
    public_ip_address  = module.firewall.public_ip_address
  }
}

output "probe_private_ip_addresses" {
  description = "Private IP addresses for optional test probes."
  value       = { for name, probe in module.probe : name => probe.private_ip_address }
}

output "probe_resource_ids" {
  description = "VM and NIC resource IDs used by optional live-validation probes."
  value = {
    for name, probe in module.probe : name => {
      vm  = probe.id
      nic = probe.network_interface_id
    }
  }
}

output "topology_mode" {
  description = "Connectivity topology represented by the current goal state."
  value       = var.topology_mode
}

output "environment" {
  description = "Deployment profile name used for this state."
  value       = var.environment
}

output "location" {
  description = "Azure region containing the lab and AVNM deployments."
  value       = var.location
}
