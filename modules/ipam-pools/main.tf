# =============================================================================
# AVNM IPAM POOLS - STABLE 2025-05-01 API THROUGH AZAPI
# =============================================================================

resource "azapi_resource" "root" {
  type      = "Microsoft.Network/networkManagers/ipamPools@2025-05-01"
  name      = var.root_pool_name
  parent_id = var.network_manager_id
  location  = var.location
  tags      = var.tags

  body = {
    properties = {
      addressPrefixes = [var.root_pool_prefix]
      description     = "Root IPv4 address space for the AVNM IPAM lab"
      displayName     = "AVNM lab root pool"
      parentPoolName  = ""
    }
  }

  response_export_values = ["id", "properties.addressPrefixes", "properties.provisioningState"]
}

resource "azapi_resource" "hub" {
  type      = "Microsoft.Network/networkManagers/ipamPools@2025-05-01"
  name      = var.hub_pool_name
  parent_id = var.network_manager_id
  location  = var.location
  tags      = var.tags

  body = {
    properties = {
      addressPrefixes = [var.hub_pool_prefix]
      description     = "Child pool for the Azure Firewall hub VNet"
      displayName     = "Hub networks"
      parentPoolName  = var.root_pool_name
    }
  }

  response_export_values = ["id", "properties.addressPrefixes", "properties.provisioningState"]
  depends_on             = [azapi_resource.root]
}

resource "azapi_resource" "workload" {
  type      = "Microsoft.Network/networkManagers/ipamPools@2025-05-01"
  name      = var.workload_pool_name
  parent_id = var.network_manager_id
  location  = var.location
  tags      = var.tags

  body = {
    properties = {
      addressPrefixes = [var.workload_pool_prefix]
      description     = "Child pool for dynamically grouped workload VNets"
      displayName     = "Workload networks"
      parentPoolName  = var.root_pool_name
    }
  }

  response_export_values = ["id", "properties.addressPrefixes", "properties.provisioningState"]
  depends_on             = [azapi_resource.root]
}
