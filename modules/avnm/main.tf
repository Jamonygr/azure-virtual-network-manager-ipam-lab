# =============================================================================
# AVNM NETWORK GROUPS AND DYNAMIC AZURE POLICY MEMBERSHIP
# =============================================================================

resource "azurerm_network_manager_network_group" "managed" {
  name               = "ng-managed-${var.name_suffix}"
  network_manager_id = var.network_manager_id
  description        = "All VNets tagged avnm-managed=true"
  member_type        = "VirtualNetwork"
}

resource "azurerm_network_manager_network_group" "workloads" {
  name               = "ng-workloads-${var.name_suffix}"
  network_manager_id = var.network_manager_id
  description        = "VNets tagged avnm-role=workload"
  member_type        = "VirtualNetwork"
}

resource "azurerm_policy_definition" "managed_membership" {
  name         = "avnm-managed-${var.name_suffix}"
  policy_type  = "Custom"
  mode         = "Microsoft.Network.Data"
  display_name = "AVNM dynamic membership - managed networks"
  description  = "Adds VNets tagged avnm-managed=true to the managed network group."

  metadata = jsonencode({
    category = "Azure Virtual Network Manager"
    version  = "1.0.0"
  })

  policy_rule = jsonencode({
    "if" = {
      allOf = [
        {
          field  = "type"
          equals = "Microsoft.Network/virtualNetworks"
        },
        {
          field  = "tags['avnm-managed']"
          equals = "true"
        }
      ]
    }
    "then" = {
      effect = "addToNetworkGroup"
      details = {
        networkGroupId = azurerm_network_manager_network_group.managed.id
      }
    }
  })
}

resource "azurerm_policy_definition" "workload_membership" {
  name         = "avnm-workload-${var.name_suffix}"
  policy_type  = "Custom"
  mode         = "Microsoft.Network.Data"
  display_name = "AVNM dynamic membership - workload networks"
  description  = "Adds VNets tagged avnm-role=workload to the workload network group."

  metadata = jsonencode({
    category = "Azure Virtual Network Manager"
    version  = "1.0.0"
  })

  policy_rule = jsonencode({
    "if" = {
      allOf = [
        {
          field  = "type"
          equals = "Microsoft.Network/virtualNetworks"
        },
        {
          field  = "tags['avnm-role']"
          equals = "workload"
        }
      ]
    }
    "then" = {
      effect = "addToNetworkGroup"
      details = {
        networkGroupId = azurerm_network_manager_network_group.workloads.id
      }
    }
  })
}

resource "azurerm_subscription_policy_assignment" "managed_membership" {
  name                 = "avnm-managed-${var.name_suffix}"
  display_name         = "AVNM managed network membership"
  description          = "Continuously maintains the managed AVNM network group from VNet tags."
  subscription_id      = var.subscription_id
  policy_definition_id = azurerm_policy_definition.managed_membership.id
  enforce              = true
}

resource "azurerm_subscription_policy_assignment" "workload_membership" {
  name                 = "avnm-workload-${var.name_suffix}"
  display_name         = "AVNM workload network membership"
  description          = "Continuously maintains the workload AVNM network group from VNet tags."
  subscription_id      = var.subscription_id
  policy_definition_id = azurerm_policy_definition.workload_membership.id
  enforce              = true
}

# =============================================================================
# SELECTABLE CONNECTIVITY GOAL STATE
# =============================================================================

resource "azurerm_network_manager_connectivity_configuration" "this" {
  name                  = "cc-${lower(var.topology_mode)}-${var.name_suffix}"
  network_manager_id    = var.network_manager_id
  connectivity_topology = var.topology_mode
  description           = "Selectable ${var.topology_mode} topology managed by Terraform"

  delete_existing_peering_enabled = false
  global_mesh_enabled             = false

  applies_to_group {
    group_connectivity  = var.topology_mode == "Mesh" ? "DirectlyConnected" : "None"
    network_group_id    = var.topology_mode == "Mesh" ? azurerm_network_manager_network_group.managed.id : azurerm_network_manager_network_group.workloads.id
    global_mesh_enabled = false
    use_hub_gateway     = false
  }

  dynamic "hub" {
    for_each = var.topology_mode == "HubAndSpoke" ? [1] : []

    content {
      resource_id   = var.hub_vnet_id
      resource_type = "Microsoft.Network/virtualNetworks"
    }
  }
}

# =============================================================================
# SECURITY ADMIN BASELINE
# =============================================================================

resource "azurerm_network_manager_security_admin_configuration" "baseline" {
  name               = "sac-baseline-${var.name_suffix}"
  network_manager_id = var.network_manager_id
  description        = "Central workload security baseline"
}

resource "azurerm_network_manager_admin_rule_collection" "workloads" {
  name                            = "arc-workloads-${var.name_suffix}"
  security_admin_configuration_id = azurerm_network_manager_security_admin_configuration.baseline.id
  network_group_ids               = [azurerm_network_manager_network_group.workloads.id]
  description                     = "Security admin rules applied to dynamically grouped workload VNets"
}

resource "azurerm_network_manager_admin_rule" "allow_management_ssh" {
  name                     = "always-allow-management-ssh"
  admin_rule_collection_id = azurerm_network_manager_admin_rule_collection.workloads.id
  action                   = "AlwaysAllow"
  direction                = "Inbound"
  priority                 = 100
  protocol                 = "Tcp"
  # Security admin rules reject "*"; omitted source ports mean any port.
  destination_port_ranges = ["22"]
  description             = "Narrow break-glass SSH path from the hub management subnet"

  source {
    address_prefix_type = "IPPrefix"
    address_prefix      = var.hub_management_prefix
  }

  destination {
    address_prefix_type = "IPPrefix"
    address_prefix      = var.workload_address_space
  }
}

resource "azurerm_network_manager_admin_rule" "deny_inbound_internet" {
  name                     = "deny-inbound-internet"
  admin_rule_collection_id = azurerm_network_manager_admin_rule_collection.workloads.id
  action                   = "Deny"
  direction                = "Inbound"
  priority                 = 200
  protocol                 = "Any"
  # No port ranges: protocol Any matches every port.
  description = "Deny unsolicited inbound Internet traffic to workload VNets"

  source {
    address_prefix_type = "ServiceTag"
    address_prefix      = "Internet"
  }

  destination {
    address_prefix_type = "IPPrefix"
    address_prefix      = var.workload_address_space
  }
}

resource "azurerm_network_manager_admin_rule" "deny_outbound_smb" {
  name                     = "deny-outbound-smb"
  admin_rule_collection_id = azurerm_network_manager_admin_rule_collection.workloads.id
  action                   = "Deny"
  direction                = "Outbound"
  priority                 = 300
  protocol                 = "Tcp"
  # Security admin rules reject "*"; omitted source ports mean any port.
  destination_port_ranges = ["445"]
  description             = "Block SMB to the Internet across every workload VNet"

  source {
    address_prefix_type = "IPPrefix"
    address_prefix      = var.workload_address_space
  }

  destination {
    address_prefix_type = "ServiceTag"
    address_prefix      = "Internet"
  }
}

# =============================================================================
# CENTRALLY MANAGED UDR CONFIGURATION
# =============================================================================

resource "azurerm_network_manager_routing_configuration" "firewall" {
  name                   = "rc-firewall-${var.name_suffix}"
  network_manager_id     = var.network_manager_id
  description            = "Central routes from workload VNets through Azure Firewall"
  route_table_usage_mode = "ManagedOnly"
}

resource "azurerm_network_manager_routing_rule_collection" "workloads" {
  name                          = "rrc-workloads-${var.name_suffix}"
  routing_configuration_id      = azurerm_network_manager_routing_configuration.firewall.id
  network_group_ids             = [azurerm_network_manager_network_group.workloads.id]
  bgp_route_propagation_enabled = false
  description                   = "Managed routes for every workload subnet"
}

resource "azapi_resource" "default_to_firewall" {
  type      = "Microsoft.Network/networkManagers/routingConfigurations/ruleCollections/rules@2025-01-01"
  name      = "default-to-firewall"
  parent_id = azurerm_network_manager_routing_rule_collection.workloads.id

  body = {
    properties = {
      description = "Route Internet-bound traffic through Azure Firewall"
      destination = {
        type               = "AddressPrefix"
        destinationAddress = "0.0.0.0/0"
      }
      nextHop = {
        nextHopType    = "VirtualAppliance"
        nextHopAddress = var.firewall_private_ip
      }
    }
  }

  response_export_values = ["id", "properties.provisioningState"]
}

resource "azapi_resource" "private_to_firewall" {
  type      = "Microsoft.Network/networkManagers/routingConfigurations/ruleCollections/rules@2025-01-01"
  name      = "private-to-firewall"
  parent_id = azurerm_network_manager_routing_rule_collection.workloads.id

  body = {
    properties = {
      description = "Route non-local private traffic through Azure Firewall"
      destination = {
        type               = "AddressPrefix"
        destinationAddress = "10.0.0.0/8"
      }
      nextHop = {
        nextHopType    = "VirtualAppliance"
        nextHopAddress = var.firewall_private_ip
      }
    }
  }

  response_export_values = ["id", "properties.provisioningState"]
}

# =============================================================================
# REGIONAL DEPLOYMENTS - TRIGGERS RECOMMIT CHANGED GOAL STATE
# =============================================================================

resource "azurerm_network_manager_deployment" "connectivity" {
  network_manager_id = var.network_manager_id
  location           = var.location
  scope_access       = "Connectivity"
  configuration_ids  = [azurerm_network_manager_connectivity_configuration.this.id]

  triggers = {
    goal_state = sha256(jsonencode({
      topology       = var.topology_mode
      hub            = var.hub_vnet_id
      managed_group  = azurerm_network_manager_network_group.managed.id
      workload_group = azurerm_network_manager_network_group.workloads.id
    }))
  }
}

resource "azurerm_network_manager_deployment" "security" {
  network_manager_id = var.network_manager_id
  location           = var.location
  scope_access       = "SecurityAdmin"
  configuration_ids  = [azurerm_network_manager_security_admin_configuration.baseline.id]

  triggers = {
    rules = sha256(jsonencode({
      allow_management_ssh = azurerm_network_manager_admin_rule.allow_management_ssh.id
      deny_inbound         = azurerm_network_manager_admin_rule.deny_inbound_internet.id
      deny_smb             = azurerm_network_manager_admin_rule.deny_outbound_smb.id
    }))
  }

  depends_on = [
    azurerm_network_manager_admin_rule.allow_management_ssh,
    azurerm_network_manager_admin_rule.deny_inbound_internet,
    azurerm_network_manager_admin_rule.deny_outbound_smb
  ]
}

resource "azurerm_network_manager_deployment" "routing" {
  network_manager_id = var.network_manager_id
  location           = var.location
  scope_access       = "Routing"
  configuration_ids  = [azurerm_network_manager_routing_configuration.firewall.id]

  triggers = {
    rules = sha256(jsonencode({
      firewall_ip  = var.firewall_private_ip
      default_rule = azapi_resource.default_to_firewall.id
      private_rule = azapi_resource.private_to_firewall.id
    }))
  }

  depends_on = [
    azapi_resource.default_to_firewall,
    azapi_resource.private_to_firewall
  ]
}
