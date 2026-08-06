# =============================================================================
# AZURE VIRTUAL NETWORK MANAGER IPAM LAB - ROOT ORCHESTRATION
# IPAM | Dynamic Groups | Connectivity | Security Admin | Routing | Firewall
# =============================================================================

data "azurerm_subscription" "current" {}

resource "azurerm_resource_group" "avnm" {
  name     = "rg-avnm-${var.environment}-${local.location_short}"
  location = var.location
  tags     = local.common_tags
}

resource "azurerm_resource_group" "hub" {
  name     = "rg-hub-${var.environment}-${local.location_short}"
  location = var.location
  tags     = local.common_tags
}

resource "azurerm_resource_group" "workload" {
  for_each = var.workload_names

  name     = "rg-${each.value}-${var.environment}-${local.location_short}"
  location = var.location
  tags     = local.common_tags
}

resource "azurerm_resource_group" "monitoring" {
  count = var.enable_diagnostics ? 1 : 0

  name     = "rg-monitoring-${var.environment}-${local.location_short}"
  location = var.location
  tags     = local.common_tags
}

resource "azurerm_network_manager" "this" {
  name                = "vnm-${local.name_prefix}"
  location            = azurerm_resource_group.avnm.location
  resource_group_name = azurerm_resource_group.avnm.name
  description         = "AVNM IPAM lab with selectable hub-spoke and mesh connectivity"

  scope {
    subscription_ids = [data.azurerm_subscription.current.id]
  }

  scope_accesses = ["Connectivity", "SecurityAdmin", "Routing"]
  tags           = local.common_tags

  # The Network Manager RP rewrites tag keys to camelCase, causing a permadiff.
  lifecycle {
    ignore_changes = [tags]
  }
}

module "ipam" {
  source = "./modules/ipam-pools"

  network_manager_id   = azurerm_network_manager.this.id
  location             = var.location
  root_pool_name       = "ipam-root-${local.name_prefix}"
  root_pool_prefix     = var.ipam_root_prefix
  hub_pool_name        = "ipam-hub-${local.name_prefix}"
  hub_pool_prefix      = var.ipam_hub_pool_prefix
  workload_pool_name   = "ipam-workload-${local.name_prefix}"
  workload_pool_prefix = var.ipam_workload_pool_prefix
  tags                 = local.common_tags
}

module "hub_vnet" {
  source = "./modules/ipam-vnet"

  name                = "vnet-hub-${local.name_prefix}"
  resource_group_name = azurerm_resource_group.hub.name
  location            = azurerm_resource_group.hub.location
  ipam_pool_id        = module.ipam.hub_pool_id
  prefix_length       = var.hub_vnet_prefix_length
  subnets             = local.hub_subnets
  tags = merge(local.common_tags, {
    avnm-managed = "true"
    avnm-role    = "hub"
  })
}

module "workload_vnet" {
  source   = "./modules/ipam-vnet"
  for_each = var.workload_names

  name                = "vnet-${each.value}-${local.name_prefix}"
  resource_group_name = azurerm_resource_group.workload[each.value].name
  location            = azurerm_resource_group.workload[each.value].location
  ipam_pool_id        = module.ipam.workload_pool_id
  prefix_length       = var.workload_vnet_prefix_length
  subnets             = local.workload_subnets
  tags = merge(local.common_tags, {
    avnm-managed = "true"
    avnm-role    = "workload"
    Workload     = each.value
  })
}

module "firewall" {
  source = "./modules/firewall"

  name                          = "afw-${local.name_prefix}"
  policy_name                   = "afwp-${local.name_prefix}"
  resource_group_name           = azurerm_resource_group.hub.name
  location                      = azurerm_resource_group.hub.location
  firewall_subnet_id            = module.hub_vnet.subnet_ids["AzureFirewallSubnet"]
  firewall_management_subnet_id = module.hub_vnet.subnet_ids["AzureFirewallManagementSubnet"]
  sku_tier                      = var.firewall_sku_tier
  workload_address_prefix       = var.ipam_workload_pool_prefix
  tags                          = local.common_tags
}

module "probe" {
  source   = "./modules/probe-vm"
  for_each = var.deploy_test_vms ? var.workload_names : toset([])

  name                   = "vm-probe-${each.value}-${var.environment}-${local.location_short}"
  resource_group_name    = azurerm_resource_group.workload[each.value].name
  location               = azurerm_resource_group.workload[each.value].location
  subnet_id              = module.workload_vnet[each.value].subnet_ids["WorkloadSubnet"]
  workload_address_space = var.ipam_workload_pool_prefix
  vm_size                = var.test_vm_size
  admin_ssh_public_key   = var.admin_ssh_public_key
  tags                   = local.common_tags
}

module "avnm_configuration" {
  source = "./modules/avnm"

  network_manager_id     = azurerm_network_manager.this.id
  subscription_id        = data.azurerm_subscription.current.id
  location               = var.location
  name_suffix            = local.name_prefix
  topology_mode          = var.topology_mode
  hub_vnet_id            = module.hub_vnet.id
  hub_management_prefix  = module.hub_vnet.subnet_prefixes["ManagementSubnet"]
  workload_address_space = var.ipam_workload_pool_prefix
  firewall_private_ip    = module.firewall.private_ip_address
}

resource "azurerm_log_analytics_workspace" "this" {
  count = var.enable_diagnostics ? 1 : 0

  name                = "law-${local.name_prefix}"
  location            = azurerm_resource_group.monitoring[0].location
  resource_group_name = azurerm_resource_group.monitoring[0].name
  sku                 = "PerGB2018"
  retention_in_days   = var.log_retention_days
  daily_quota_gb      = 1
  tags                = local.common_tags
}

resource "azurerm_monitor_diagnostic_setting" "network_manager" {
  count = var.enable_diagnostics ? 1 : 0

  name                       = "diag-avnm-to-law"
  target_resource_id         = azurerm_network_manager.this.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.this[0].id

  # Network Manager supports log export only; metric export is rejected.
  enabled_log {
    category_group = "allLogs"
  }
}

resource "azurerm_monitor_diagnostic_setting" "firewall" {
  count = var.enable_diagnostics ? 1 : 0

  name                       = "diag-firewall-to-law"
  target_resource_id         = module.firewall.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.this[0].id

  enabled_log {
    category_group = "allLogs"
  }

  enabled_metric {
    category = "AllMetrics"
  }
}

check "ipam_children_are_inside_root" {
  assert {
    condition = (
      local.ipam_networks.hub.first >= local.ipam_networks.root.first &&
      local.ipam_networks.hub.last <= local.ipam_networks.root.last &&
      local.ipam_networks.workload.first >= local.ipam_networks.root.first &&
      local.ipam_networks.workload.last <= local.ipam_networks.root.last
    )
    error_message = "Both child IPAM pools must be contained by ipam_root_prefix."
  }
}

check "ipam_child_pools_do_not_share_network" {
  assert {
    condition = (
      local.ipam_networks.hub.last < local.ipam_networks.workload.first ||
      local.ipam_networks.workload.last < local.ipam_networks.hub.first
    )
    error_message = "Hub and workload IPAM child pools must not overlap."
  }
}

check "vnet_allocations_fit_child_pools" {
  assert {
    condition = (
      var.hub_vnet_prefix_length >= tonumber(split("/", var.ipam_hub_pool_prefix)[1]) &&
      var.workload_vnet_prefix_length >= tonumber(split("/", var.ipam_workload_pool_prefix)[1])
    )
    error_message = "VNet prefix lengths must be equal to or more specific than their child IPAM pools."
  }
}
