package avnm_lab

import rego.v1

deny contains msg if {
  some change in input.resource_changes
  change.type == "azurerm_virtual_network"
  object.get(change.change.after, "address_space", null) != null
  msg := sprintf("%s declares a static address_space; VNets must request space from IPAM", [change.address])
}

deny contains msg if {
  some change in input.resource_changes
  change.type == "azurerm_subnet"
  object.get(change.change.after, "default_outbound_access_enabled", true)
  msg := sprintf("%s enables default outbound access", [change.address])
}

deny contains msg if {
  some change in input.resource_changes
  change.type == "azurerm_linux_virtual_machine"
  count(object.get(change.change.after, "network_interface_ids", [])) == 0
  msg := sprintf("%s has no private network interface", [change.address])
}

deny contains msg if {
  some change in input.resource_changes
  change.type == "azurerm_firewall"
  change.change.after.sku_tier == "Basic"
  count(object.get(change.change.after, "management_ip_configuration", [])) != 1
  msg := sprintf("%s is Firewall Basic without exactly one management interface", [change.address])
}

deny contains msg if {
  some change in input.resource_changes
  change.type == "azurerm_network_manager"
  not "Routing" in change.change.after.scope_accesses
  msg := sprintf("%s does not grant AVNM Routing scope access", [change.address])
}

deny contains msg if {
  some change in input.resource_changes
  change.type == "azurerm_network_manager_routing_configuration"
  change.change.after.route_table_usage_mode != "ManagedOnly"
  msg := sprintf("%s must use ManagedOnly route-table mode", [change.address])
}

deny contains msg if {
  some change in input.resource_changes
  change.type == "azapi_resource"
  endswith(change.change.after.type, "/rules@2025-01-01")
  change.change.after.body.properties.nextHop.nextHopType != "VirtualAppliance"
  msg := sprintf("%s must use a VirtualAppliance next hop", [change.address])
}

deny contains msg if {
  some change in input.resource_changes
  change.type == "azapi_resource"
  endswith(change.change.after.type, "/rules@2025-01-01")
  change.change.after.body.properties.nextHop.nextHopAddress == ""
  msg := sprintf("%s has an empty centralized firewall next-hop address", [change.address])
}
