variable "name" {
  description = "Probe VM name."
  type        = string
}

variable "resource_group_name" {
  description = "Workload resource group name."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "subnet_id" {
  description = "Private workload subnet ID."
  type        = string
}

variable "workload_address_space" {
  description = "Workload pool CIDR allowed to reach the probe service."
  type        = string
}

variable "vm_size" {
  description = "Probe VM size."
  type        = string
  default     = "Standard_B1s"
}

variable "admin_ssh_public_key" {
  description = "SSH public key. No private key is generated or stored."
  type        = string
  nullable    = false
}

variable "tags" {
  description = "Tags applied to probe resources."
  type        = map(string)
  default     = {}
}
