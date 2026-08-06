variable "network_manager_id" {
  description = "Azure Virtual Network Manager resource ID."
  type        = string
}

variable "subscription_id" {
  description = "Full Azure subscription resource ID used for policy assignment."
  type        = string
}

variable "location" {
  description = "Region where AVNM goal state is deployed."
  type        = string
}

variable "name_suffix" {
  description = "Stable suffix for configuration and policy names."
  type        = string
}

variable "topology_mode" {
  description = "HubAndSpoke or Mesh."
  type        = string

  validation {
    condition     = contains(["HubAndSpoke", "Mesh"], var.topology_mode)
    error_message = "topology_mode must be HubAndSpoke or Mesh."
  }
}

variable "hub_vnet_id" {
  description = "Hub VNet ID used by hub-spoke connectivity."
  type        = string
}

variable "hub_management_prefix" {
  description = "Narrow hub management subnet allowed through the security baseline."
  type        = string
}

variable "workload_address_space" {
  description = "Workload IPAM child pool prefix."
  type        = string
}

variable "firewall_private_ip" {
  description = "Azure Firewall private IP used as AVNM routing next hop."
  type        = string
}
