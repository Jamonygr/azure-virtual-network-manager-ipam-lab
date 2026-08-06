locals {
  ipam_cidr_parts = {
    for name, cidr in {
      root     = var.ipam_root_prefix
      hub      = var.ipam_hub_pool_prefix
      workload = var.ipam_workload_pool_prefix
      } : name => {
      octets        = try([for octet in split(".", split("/", cidr)[0]) : tonumber(octet)], [0, 0, 0, 0])
      prefix_length = try(tonumber(split("/", cidr)[1]), 32)
    }
  }

  ipam_networks = {
    for name, parts in local.ipam_cidr_parts : name => {
      first = sum([for index, octet in parts.octets : octet * pow(256, 3 - index)])
      last  = sum([for index, octet in parts.octets : octet * pow(256, 3 - index)]) + pow(2, 32 - parts.prefix_length) - 1
    }
  }

  normalized_location = lower(replace(var.location, " ", ""))
  location_short = lookup({
    westeurope  = "weu"
    northeurope = "neu"
    eastus      = "eus"
    eastus2     = "eus2"
    westus2     = "wus2"
  }, local.normalized_location, substr(local.normalized_location, 0, min(6, length(local.normalized_location))))

  name_prefix = "${var.project}-${var.environment}-${local.location_short}"

  common_tags = merge(var.tags, {
    Environment = var.environment
    ManagedBy   = "Terraform"
    Owner       = var.owner
    Project     = var.project
    Repository  = coalesce(var.repository_url, "not-set")
  })

  hub_subnets = {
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

  workload_subnets = {
    WorkloadSubnet = {
      newbits                           = 8
      netnum                            = 0
      default_outbound_access_enabled   = false
      private_endpoint_network_policies = "Enabled"
    }
  }
}
