# =============================================================================
# IPAM-BACKED VNET - SUBNETS ARE DERIVED AFTER AZURE ALLOCATES THE VNET CIDR
# =============================================================================

resource "azurerm_virtual_network" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location

  ip_address_pool {
    id                     = var.ipam_pool_id
    number_of_ip_addresses = tostring(pow(2, 32 - var.prefix_length))
  }

  tags = var.tags
}

locals {
  allocated_prefix = one(azurerm_virtual_network.this.ip_address_pool[0].allocated_ip_address_prefixes)
}

resource "azurerm_subnet" "this" {
  for_each = var.subnets

  name                                          = each.key
  resource_group_name                           = var.resource_group_name
  virtual_network_name                          = azurerm_virtual_network.this.name
  address_prefixes                              = [cidrsubnet(local.allocated_prefix, each.value.newbits, each.value.netnum)]
  default_outbound_access_enabled               = each.value.default_outbound_access_enabled
  private_endpoint_network_policies             = each.value.private_endpoint_network_policies
  private_link_service_network_policies_enabled = true
}
