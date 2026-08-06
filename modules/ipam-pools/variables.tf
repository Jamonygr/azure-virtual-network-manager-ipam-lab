variable "network_manager_id" {
  description = "Parent Azure Virtual Network Manager resource ID."
  type        = string
}

variable "location" {
  description = "Azure region for the pools."
  type        = string
}

variable "root_pool_name" {
  description = "Root IPAM pool name."
  type        = string
}

variable "root_pool_prefix" {
  description = "Root IPv4 CIDR."
  type        = string
}

variable "hub_pool_name" {
  description = "Hub child pool name."
  type        = string
}

variable "hub_pool_prefix" {
  description = "Hub child pool IPv4 CIDR."
  type        = string
}

variable "workload_pool_name" {
  description = "Workload child pool name."
  type        = string
}

variable "workload_pool_prefix" {
  description = "Workload child pool IPv4 CIDR."
  type        = string
}

variable "tags" {
  description = "Tags applied to IPAM pools."
  type        = map(string)
  default     = {}
}
