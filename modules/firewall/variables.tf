variable "name" {
  description = "Azure Firewall name."
  type        = string
}

variable "policy_name" {
  description = "Firewall Policy name."
  type        = string
}

variable "resource_group_name" {
  description = "Hub resource group name."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "firewall_subnet_id" {
  description = "AzureFirewallSubnet resource ID."
  type        = string
}

variable "firewall_management_subnet_id" {
  description = "AzureFirewallManagementSubnet resource ID."
  type        = string
}

variable "sku_tier" {
  description = "Firewall SKU tier."
  type        = string

  validation {
    condition     = contains(["Basic", "Standard"], var.sku_tier)
    error_message = "sku_tier must be Basic or Standard."
  }
}

variable "workload_address_prefix" {
  description = "Source and east-west workload address pool."
  type        = string
}

variable "tags" {
  description = "Tags applied to firewall resources."
  type        = map(string)
  default     = {}
}
