variable "name" {
  description = "Virtual network name."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group containing the VNet."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "ipam_pool_id" {
  description = "AVNM IPAM pool ID used for automatic allocation."
  type        = string
}

variable "prefix_length" {
  description = "IPv4 prefix length requested from IPAM."
  type        = number

  validation {
    condition     = var.prefix_length >= 16 && var.prefix_length <= 24
    error_message = "prefix_length must be between /16 and /24."
  }
}

variable "subnets" {
  description = "Subnets derived from the allocated VNet prefix."
  type = map(object({
    newbits                           = number
    netnum                            = number
    default_outbound_access_enabled   = bool
    private_endpoint_network_policies = string
  }))
  default = {}
}

variable "tags" {
  description = "Tags applied to the VNet."
  type        = map(string)
  default     = {}
}
