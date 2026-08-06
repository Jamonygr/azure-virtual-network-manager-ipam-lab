variable "subscription_id" {
  description = "Azure subscription ID. When null, ARM_SUBSCRIPTION_ID must be set."
  type        = string
  default     = null
  nullable    = true

  validation {
    condition = var.subscription_id == null ? true : (
      can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-5][0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$", trimspace(var.subscription_id))) &&
      trimspace(var.subscription_id) != "00000000-0000-0000-0000-000000000000"
    )
    error_message = "subscription_id must be a non-zero GUID or null."
  }
}

variable "project" {
  description = "Short project name used in resource names."
  type        = string
  default     = "avnm-ipam"

  validation {
    condition     = can(regex("^[a-z0-9-]{3,20}$", var.project))
    error_message = "project must contain 3-20 lowercase letters, numbers, or hyphens."
  }
}

variable "environment" {
  description = "Deployment profile name."
  type        = string
  default     = "lab"

  validation {
    condition     = contains(["cheap-lab", "hub-spoke", "mesh", "standard", "lab"], var.environment)
    error_message = "environment must be cheap-lab, hub-spoke, mesh, standard, or lab."
  }
}

variable "location" {
  description = "Azure region for all lab resources."
  type        = string
  default     = "westeurope"

  validation {
    condition     = length(trimspace(var.location)) > 0
    error_message = "location cannot be empty."
  }
}

variable "owner" {
  description = "Owner tag applied to resources."
  type        = string
  default     = "Lab-User"
}

variable "repository_url" {
  description = "Repository URL written to resource tags."
  type        = string
  default     = "https://github.com/Jamonygr/azure-virtual-network-manager-ipam-lab"
  nullable    = true
}

variable "topology_mode" {
  description = "AVNM connectivity topology to deploy."
  type        = string
  default     = "HubAndSpoke"

  validation {
    condition     = contains(["HubAndSpoke", "Mesh"], var.topology_mode)
    error_message = "topology_mode must be HubAndSpoke or Mesh."
  }
}

variable "workload_names" {
  description = "Stable workload VNet names. At least two are required to demonstrate topology behavior."
  type        = set(string)
  default     = ["app", "data"]

  validation {
    condition = length(var.workload_names) >= 2 && alltrue([
      for name in var.workload_names : can(regex("^[a-z][a-z0-9-]{1,14}$", name))
    ])
    error_message = "Provide at least two workload names containing 2-15 lowercase letters, numbers, or hyphens."
  }
}

variable "ipam_root_prefix" {
  description = "Root IPv4 IPAM pool prefix. Treat as immutable after deployment."
  type        = string
  default     = "10.0.0.0/8"

  validation {
    condition = (
      can(cidrhost(var.ipam_root_prefix, 0)) &&
      !strcontains(var.ipam_root_prefix, ":") &&
      try(split("/", var.ipam_root_prefix)[0] == cidrhost(var.ipam_root_prefix, 0), false)
    )
    error_message = "ipam_root_prefix must be a canonical IPv4 network CIDR."
  }
}

variable "ipam_hub_pool_prefix" {
  description = "Child pool used by the hub VNet. Treat as immutable after deployment."
  type        = string
  default     = "10.0.0.0/12"

  validation {
    condition = (
      can(cidrhost(var.ipam_hub_pool_prefix, 0)) &&
      !strcontains(var.ipam_hub_pool_prefix, ":") &&
      try(split("/", var.ipam_hub_pool_prefix)[0] == cidrhost(var.ipam_hub_pool_prefix, 0), false)
    )
    error_message = "ipam_hub_pool_prefix must be a canonical IPv4 network CIDR."
  }
}

variable "ipam_workload_pool_prefix" {
  description = "Child pool used for workload VNet allocations. Treat as immutable after deployment."
  type        = string
  default     = "10.16.0.0/12"

  validation {
    condition = (
      can(cidrhost(var.ipam_workload_pool_prefix, 0)) &&
      !strcontains(var.ipam_workload_pool_prefix, ":") &&
      try(split("/", var.ipam_workload_pool_prefix)[0] == cidrhost(var.ipam_workload_pool_prefix, 0), false)
    )
    error_message = "ipam_workload_pool_prefix must be a canonical IPv4 network CIDR."
  }
}

variable "hub_vnet_prefix_length" {
  description = "Prefix length requested from the hub child pool."
  type        = number
  default     = 16

  validation {
    condition     = var.hub_vnet_prefix_length >= 16 && var.hub_vnet_prefix_length <= 20
    error_message = "hub_vnet_prefix_length must be between /16 and /20."
  }
}

variable "workload_vnet_prefix_length" {
  description = "Prefix length requested for each workload VNet."
  type        = number
  default     = 16

  validation {
    condition     = var.workload_vnet_prefix_length >= 16 && var.workload_vnet_prefix_length <= 22
    error_message = "workload_vnet_prefix_length must be between /16 and /22."
  }
}

variable "firewall_sku_tier" {
  description = "Azure Firewall tier. Basic is the lab default; Standard is available for richer scenarios."
  type        = string
  default     = "Basic"

  validation {
    condition     = contains(["Basic", "Standard"], var.firewall_sku_tier)
    error_message = "firewall_sku_tier must be Basic or Standard."
  }
}

variable "deploy_test_vms" {
  description = "Deploy private Linux probe VMs in workload VNets."
  type        = bool
  default     = false
}

variable "test_vm_size" {
  description = "Azure VM size for optional private probes."
  type        = string
  default     = "Standard_B1s"
}

variable "admin_ssh_public_key" {
  description = "SSH public key for optional probes. The CI workflow creates an ephemeral key when needed."
  type        = string
  default     = null
  nullable    = true

  validation {
    condition = !var.deploy_test_vms || (
      var.admin_ssh_public_key != null &&
      can(regex("^ssh-(rsa|ed25519) [A-Za-z0-9+/=]+(?: .*)?$", trimspace(var.admin_ssh_public_key)))
    )
    error_message = "admin_ssh_public_key must be a valid RSA or ED25519 public key when deploy_test_vms is true."
  }
}

variable "enable_diagnostics" {
  description = "Send AVNM and Azure Firewall diagnostics to Log Analytics."
  type        = bool
  default     = false
}

variable "log_retention_days" {
  description = "Log Analytics retention period."
  type        = number
  default     = 30

  validation {
    condition     = var.log_retention_days >= 30 && var.log_retention_days <= 730
    error_message = "log_retention_days must be between 30 and 730."
  }
}

variable "tags" {
  description = "Additional resource tags."
  type        = map(string)
  default     = {}
}
