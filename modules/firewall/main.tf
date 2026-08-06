# =============================================================================
# AZURE FIREWALL - BASIC BY DEFAULT, STANDARD OPT-IN
# =============================================================================

resource "azurerm_public_ip" "data" {
  name                = "pip-${var.name}-data"
  resource_group_name = var.resource_group_name
  location            = var.location
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags

  lifecycle {
    create_before_destroy = true
  }
}

resource "azurerm_public_ip" "management" {
  count = var.sku_tier == "Basic" ? 1 : 0

  name                = "pip-${var.name}-management"
  resource_group_name = var.resource_group_name
  location            = var.location
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags

  lifecycle {
    create_before_destroy = true
  }
}

resource "azurerm_firewall_policy" "this" {
  name                = var.policy_name
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = var.sku_tier
  # Basic tier only supports threat intelligence in alert mode.
  threat_intelligence_mode = var.sku_tier == "Basic" ? "Alert" : "Deny"
  private_ip_ranges        = ["10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16"]
  tags                     = var.tags

  # DNS proxy is a Standard/Premium-only feature.
  dynamic "dns" {
    for_each = var.sku_tier == "Basic" ? [] : [1]

    content {
      proxy_enabled = true
    }
  }
}

resource "azurerm_firewall_policy_rule_collection_group" "lab" {
  name               = "rcg-lab-baseline"
  firewall_policy_id = azurerm_firewall_policy.this.id
  priority           = 100

  network_rule_collection {
    name     = "network-egress"
    priority = 100
    action   = "Allow"

    rule {
      name                  = "allow-azure-dns"
      protocols             = ["TCP", "UDP"]
      source_addresses      = [var.workload_address_prefix]
      destination_addresses = ["168.63.129.16"]
      destination_ports     = ["53"]
    }

    rule {
      name                  = "allow-web-egress"
      protocols             = ["TCP"]
      source_addresses      = [var.workload_address_prefix]
      destination_addresses = ["*"]
      destination_ports     = ["80", "443"]
    }

    rule {
      name                  = "allow-probe-east-west"
      protocols             = ["TCP"]
      source_addresses      = [var.workload_address_prefix]
      destination_addresses = [var.workload_address_prefix]
      destination_ports     = ["8080"]
    }
  }
}

resource "azurerm_firewall" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  sku_name            = "AZFW_VNet"
  sku_tier            = var.sku_tier
  firewall_policy_id  = azurerm_firewall_policy.this.id
  # Mirrors the attached policy; Basic tier only supports alert mode.
  threat_intel_mode = var.sku_tier == "Basic" ? "Alert" : "Deny"
  tags              = var.tags

  ip_configuration {
    name                 = "data"
    subnet_id            = var.firewall_subnet_id
    public_ip_address_id = azurerm_public_ip.data.id
  }

  dynamic "management_ip_configuration" {
    for_each = var.sku_tier == "Basic" ? [1] : []

    content {
      name                 = "management"
      subnet_id            = var.firewall_management_subnet_id
      public_ip_address_id = azurerm_public_ip.management[0].id
    }
  }

  depends_on = [azurerm_firewall_policy_rule_collection_group.lab]
}
