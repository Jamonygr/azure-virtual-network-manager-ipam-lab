mock_provider "azurerm" {}
mock_provider "azapi" {}

run "ipam_vnet_requests_a_16" {
  command = plan

  module {
    source = "./modules/ipam-vnet"
  }

  variables {
    name                = "vnet-test"
    resource_group_name = "rg-test"
    location            = "westeurope"
    ipam_pool_id        = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-test/providers/Microsoft.Network/networkManagers/vnm-test/ipamPools/workload"
    prefix_length       = 16
  }

  assert {
    condition     = azurerm_virtual_network.this.ip_address_pool[0].number_of_ip_addresses == "65536"
    error_message = "A /16 allocation request must ask IPAM for 65,536 addresses."
  }

  assert {
    condition     = azurerm_virtual_network.this.address_space == null
    error_message = "IPAM-backed VNets must not also declare a static address_space."
  }
}

run "subnets_are_derived_and_nonoverlapping" {
  command = plan

  module {
    source = "./modules/ipam-vnet"
  }

  variables {
    name                = "vnet-hub-test"
    resource_group_name = "rg-test"
    location            = "westeurope"
    ipam_pool_id        = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-test/providers/Microsoft.Network/networkManagers/vnm-test/ipamPools/hub"
    prefix_length       = 16
    subnets = {
      AzureFirewallSubnet = {
        newbits                           = 10
        netnum                            = 0
        default_outbound_access_enabled   = false
        private_endpoint_network_policies = "Disabled"
      }
      AzureFirewallManagementSubnet = {
        newbits                           = 10
        netnum                            = 1
        default_outbound_access_enabled   = false
        private_endpoint_network_policies = "Disabled"
      }
      ManagementSubnet = {
        newbits                           = 8
        netnum                            = 1
        default_outbound_access_enabled   = false
        private_endpoint_network_policies = "Enabled"
      }
    }
  }

  override_resource {
    target          = azurerm_virtual_network.this
    override_during = plan
    values = {
      name = "vnet-hub-test"
      ip_address_pool = {
        id                            = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-test/providers/Microsoft.Network/networkManagers/vnm-test/ipamPools/hub"
        number_of_ip_addresses        = "65536"
        allocated_ip_address_prefixes = ["10.0.0.0/16"]
      }
    }
  }

  assert {
    condition     = one(azurerm_subnet.this["AzureFirewallSubnet"].address_prefixes) == "10.0.0.0/26"
    error_message = "AzureFirewallSubnet must be derived as the first /26 of the allocated VNet."
  }

  assert {
    condition     = one(azurerm_subnet.this["AzureFirewallManagementSubnet"].address_prefixes) == "10.0.0.64/26"
    error_message = "AzureFirewallManagementSubnet must be the next nonoverlapping /26."
  }

  assert {
    condition     = one(azurerm_subnet.this["ManagementSubnet"].address_prefixes) == "10.0.1.0/24"
    error_message = "ManagementSubnet must be derived without overlapping either firewall subnet."
  }
}

run "basic_firewall_has_management_interface" {
  command = plan

  module {
    source = "./modules/firewall"
  }

  variables {
    name                          = "afw-test"
    policy_name                   = "afwp-test"
    resource_group_name           = "rg-test"
    location                      = "westeurope"
    firewall_subnet_id            = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-test/subnets/AzureFirewallSubnet"
    firewall_management_subnet_id = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-test/subnets/AzureFirewallManagementSubnet"
    sku_tier                      = "Basic"
    workload_address_prefix       = "10.16.0.0/12"
  }

  assert {
    condition     = length(azurerm_public_ip.management) == 1
    error_message = "Firewall Basic must include a dedicated management public IP."
  }

  assert {
    condition     = length(azurerm_firewall.this.management_ip_configuration) == 1
    error_message = "Firewall Basic must include a management IP configuration."
  }
}

run "standard_firewall_omits_management_interface" {
  command = plan

  module {
    source = "./modules/firewall"
  }

  variables {
    name                          = "afw-test"
    policy_name                   = "afwp-test"
    resource_group_name           = "rg-test"
    location                      = "westeurope"
    firewall_subnet_id            = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-test/subnets/AzureFirewallSubnet"
    firewall_management_subnet_id = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-test/subnets/AzureFirewallManagementSubnet"
    sku_tier                      = "Standard"
    workload_address_prefix       = "10.16.0.0/12"
  }

  assert {
    condition     = length(azurerm_public_ip.management) == 0
    error_message = "The Standard profile should not create an unused management public IP."
  }

  assert {
    condition     = length(azurerm_firewall.this.management_ip_configuration) == 0
    error_message = "The Standard profile should use the data-plane IP configuration only."
  }
}

run "hub_spoke_goal_state" {
  command = plan

  module {
    source = "./modules/avnm"
  }

  variables {
    network_manager_id     = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-test/providers/Microsoft.Network/networkManagers/vnm-test"
    subscription_id        = "/subscriptions/11111111-1111-4111-8111-111111111111"
    location               = "westeurope"
    name_suffix            = "test-weu"
    topology_mode          = "HubAndSpoke"
    hub_vnet_id            = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-hub"
    hub_management_prefix  = "10.0.1.0/24"
    workload_address_space = "10.16.0.0/12"
    firewall_private_ip    = "10.0.0.4"
  }

  override_resource {
    target          = azurerm_network_manager_network_group.managed
    override_during = plan
    values = {
      id = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-test/providers/Microsoft.Network/networkManagers/vnm-test/networkGroups/managed"
    }
  }

  override_resource {
    target          = azurerm_network_manager_network_group.workloads
    override_during = plan
    values = {
      id = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-test/providers/Microsoft.Network/networkManagers/vnm-test/networkGroups/workloads"
    }
  }

  assert {
    condition     = azurerm_network_manager_connectivity_configuration.this.connectivity_topology == "HubAndSpoke"
    error_message = "Hub-spoke mode must create a HubAndSpoke connectivity configuration."
  }

  assert {
    condition     = length(azurerm_network_manager_connectivity_configuration.this.hub) == 1
    error_message = "Hub-spoke mode must identify exactly one hub VNet."
  }

  assert {
    condition     = one(azurerm_network_manager_connectivity_configuration.this.applies_to_group).group_connectivity == "None"
    error_message = "Hub-spoke workloads must remain isolated from direct spoke connectivity."
  }

  assert {
    condition     = azapi_resource.default_to_firewall.body.properties.nextHop.nextHopAddress == "10.0.0.4"
    error_message = "The default managed route must use the Azure Firewall private IP."
  }

  assert {
    condition     = azurerm_network_manager_admin_rule.deny_outbound_smb.priority == 300
    error_message = "The SMB deny rule must retain its documented priority."
  }

  assert {
    condition = (
      azurerm_network_manager_admin_rule.allow_management_ssh.priority == 100 &&
      azurerm_network_manager_admin_rule.deny_inbound_internet.priority == 200 &&
      azurerm_network_manager_admin_rule.deny_outbound_smb.priority == 300
    )
    error_message = "Security admin rule priorities must remain ordered 100, 200, and 300."
  }

  assert {
    condition     = azapi_resource.private_to_firewall.body.properties.nextHop.nextHopAddress == "10.0.0.4"
    error_message = "The 10.0.0.0/8 managed route must use the Azure Firewall private IP."
  }

  assert {
    condition     = jsondecode(azurerm_policy_definition.workload_membership.policy_rule).then.effect == "addToNetworkGroup"
    error_message = "Workload membership must use the AVNM addToNetworkGroup policy effect."
  }

  assert {
    condition     = jsondecode(azurerm_policy_definition.managed_membership.policy_rule)["if"].allOf[1].field == "tags['avnm-managed']"
    error_message = "Managed network membership must be selected by the avnm-managed tag."
  }

  assert {
    condition = azurerm_network_manager_deployment.connectivity.triggers.goal_state == sha256(jsonencode({
      topology       = "HubAndSpoke"
      hub            = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-hub"
      managed_group  = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-test/providers/Microsoft.Network/networkManagers/vnm-test/networkGroups/managed"
      workload_group = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-test/providers/Microsoft.Network/networkManagers/vnm-test/networkGroups/workloads"
    }))
    error_message = "The connectivity deployment trigger must hash the complete hub-spoke goal state."
  }
}

run "mesh_goal_state" {
  command = plan

  module {
    source = "./modules/avnm"
  }

  variables {
    network_manager_id     = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-test/providers/Microsoft.Network/networkManagers/vnm-test"
    subscription_id        = "/subscriptions/11111111-1111-4111-8111-111111111111"
    location               = "westeurope"
    name_suffix            = "test-weu"
    topology_mode          = "Mesh"
    hub_vnet_id            = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-hub"
    hub_management_prefix  = "10.0.1.0/24"
    workload_address_space = "10.16.0.0/12"
    firewall_private_ip    = "10.0.0.4"
  }

  override_resource {
    target          = azurerm_network_manager_network_group.managed
    override_during = plan
    values = {
      id = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-test/providers/Microsoft.Network/networkManagers/vnm-test/networkGroups/managed"
    }
  }

  override_resource {
    target          = azurerm_network_manager_network_group.workloads
    override_during = plan
    values = {
      id = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-test/providers/Microsoft.Network/networkManagers/vnm-test/networkGroups/workloads"
    }
  }

  assert {
    condition     = azurerm_network_manager_connectivity_configuration.this.connectivity_topology == "Mesh"
    error_message = "Mesh mode must create a Mesh connectivity configuration."
  }

  assert {
    condition     = length(azurerm_network_manager_connectivity_configuration.this.hub) == 0
    error_message = "Mesh mode must not retain a hub block."
  }

  assert {
    condition     = one(azurerm_network_manager_connectivity_configuration.this.applies_to_group).group_connectivity == "DirectlyConnected"
    error_message = "Mesh mode must enable direct connected-group connectivity."
  }

  assert {
    condition = azurerm_network_manager_deployment.connectivity.triggers.goal_state == sha256(jsonencode({
      topology       = "Mesh"
      hub            = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-hub"
      managed_group  = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-test/providers/Microsoft.Network/networkManagers/vnm-test/networkGroups/managed"
      workload_group = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-test/providers/Microsoft.Network/networkManagers/vnm-test/networkGroups/workloads"
    }))
    error_message = "The connectivity deployment trigger must hash the mesh goal state."
  }
}
