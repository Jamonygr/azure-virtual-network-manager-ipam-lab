## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.9.0, < 2.0.0 |
| <a name="requirement_azapi"></a> [azapi](#requirement\_azapi) | ~> 2.11.0 |
| <a name="requirement_azurerm"></a> [azurerm](#requirement\_azurerm) | ~> 4.81.0 |
| <a name="requirement_time"></a> [time](#requirement\_time) | ~> 0.13 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_azurerm"></a> [azurerm](#provider\_azurerm) | 4.81.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [azurerm_log_analytics_workspace.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/log_analytics_workspace) | resource |
| [azurerm_monitor_diagnostic_setting.firewall](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/monitor_diagnostic_setting) | resource |
| [azurerm_monitor_diagnostic_setting.network_manager](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/monitor_diagnostic_setting) | resource |
| [azurerm_network_manager.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/network_manager) | resource |
| [azurerm_resource_group.avnm](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/resource_group) | resource |
| [azurerm_resource_group.hub](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/resource_group) | resource |
| [azurerm_resource_group.monitoring](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/resource_group) | resource |
| [azurerm_resource_group.workload](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/resource_group) | resource |
| [azurerm_subscription.current](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/subscription) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_admin_ssh_public_key"></a> [admin\_ssh\_public\_key](#input\_admin\_ssh\_public\_key) | SSH public key for optional probes. The CI workflow creates an ephemeral key when needed. | `string` | `null` | no |
| <a name="input_deploy_test_vms"></a> [deploy\_test\_vms](#input\_deploy\_test\_vms) | Deploy private Linux probe VMs in workload VNets. | `bool` | `false` | no |
| <a name="input_enable_diagnostics"></a> [enable\_diagnostics](#input\_enable\_diagnostics) | Send AVNM and Azure Firewall diagnostics to Log Analytics. | `bool` | `false` | no |
| <a name="input_environment"></a> [environment](#input\_environment) | Deployment profile name. | `string` | `"lab"` | no |
| <a name="input_firewall_sku_tier"></a> [firewall\_sku\_tier](#input\_firewall\_sku\_tier) | Azure Firewall tier. Basic is the lab default; Standard is available for richer scenarios. | `string` | `"Basic"` | no |
| <a name="input_hub_vnet_prefix_length"></a> [hub\_vnet\_prefix\_length](#input\_hub\_vnet\_prefix\_length) | Prefix length requested from the hub child pool. | `number` | `16` | no |
| <a name="input_ipam_hub_pool_prefix"></a> [ipam\_hub\_pool\_prefix](#input\_ipam\_hub\_pool\_prefix) | Child pool used by the hub VNet. Treat as immutable after deployment. | `string` | `"10.0.0.0/12"` | no |
| <a name="input_ipam_root_prefix"></a> [ipam\_root\_prefix](#input\_ipam\_root\_prefix) | Root IPv4 IPAM pool prefix. Treat as immutable after deployment. | `string` | `"10.0.0.0/8"` | no |
| <a name="input_ipam_workload_pool_prefix"></a> [ipam\_workload\_pool\_prefix](#input\_ipam\_workload\_pool\_prefix) | Child pool used for workload VNet allocations. Treat as immutable after deployment. | `string` | `"10.16.0.0/12"` | no |
| <a name="input_location"></a> [location](#input\_location) | Azure region for all lab resources. | `string` | `"westeurope"` | no |
| <a name="input_log_retention_days"></a> [log\_retention\_days](#input\_log\_retention\_days) | Log Analytics retention period. | `number` | `30` | no |
| <a name="input_owner"></a> [owner](#input\_owner) | Owner tag applied to resources. | `string` | `"Lab-User"` | no |
| <a name="input_project"></a> [project](#input\_project) | Short project name used in resource names. | `string` | `"avnm-ipam"` | no |
| <a name="input_repository_url"></a> [repository\_url](#input\_repository\_url) | Repository URL written to resource tags. | `string` | `"https://github.com/Jamonygr/azure-virtual-network-manager-ipam-lab"` | no |
| <a name="input_subscription_id"></a> [subscription\_id](#input\_subscription\_id) | Azure subscription ID. When null, ARM\_SUBSCRIPTION\_ID must be set. | `string` | `null` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Additional resource tags. | `map(string)` | `{}` | no |
| <a name="input_test_vm_size"></a> [test\_vm\_size](#input\_test\_vm\_size) | Azure VM size for optional private probes. | `string` | `"Standard_B1s"` | no |
| <a name="input_topology_mode"></a> [topology\_mode](#input\_topology\_mode) | AVNM connectivity topology to deploy. | `string` | `"HubAndSpoke"` | no |
| <a name="input_workload_names"></a> [workload\_names](#input\_workload\_names) | Stable workload VNet names. At least two are required to demonstrate topology behavior. | `set(string)` | <pre>[<br/>  "app",<br/>  "data"<br/>]</pre> | no |
| <a name="input_workload_vnet_prefix_length"></a> [workload\_vnet\_prefix\_length](#input\_workload\_vnet\_prefix\_length) | Prefix length requested for each workload VNet. | `number` | `16` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_allocated_vnet_prefixes"></a> [allocated\_vnet\_prefixes](#output\_allocated\_vnet\_prefixes) | CIDR prefixes allocated by IPAM. |
| <a name="output_configuration_ids"></a> [configuration\_ids](#output\_configuration\_ids) | AVNM connectivity, security, and routing configuration IDs. |
| <a name="output_deployment_ids"></a> [deployment\_ids](#output\_deployment\_ids) | AVNM regional deployment IDs. |
| <a name="output_environment"></a> [environment](#output\_environment) | Deployment profile name used for this state. |
| <a name="output_firewall"></a> [firewall](#output\_firewall) | Azure Firewall addresses and resource ID. |
| <a name="output_ipam_pool_ids"></a> [ipam\_pool\_ids](#output\_ipam\_pool\_ids) | IPAM root and child pool resource IDs. |
| <a name="output_location"></a> [location](#output\_location) | Azure region containing the lab and AVNM deployments. |
| <a name="output_network_group_ids"></a> [network\_group\_ids](#output\_network\_group\_ids) | Dynamic AVNM network group IDs. |
| <a name="output_network_manager_id"></a> [network\_manager\_id](#output\_network\_manager\_id) | Azure Virtual Network Manager resource ID. |
| <a name="output_probe_private_ip_addresses"></a> [probe\_private\_ip\_addresses](#output\_probe\_private\_ip\_addresses) | Private IP addresses for optional test probes. |
| <a name="output_probe_resource_ids"></a> [probe\_resource\_ids](#output\_probe\_resource\_ids) | VM and NIC resource IDs used by optional live-validation probes. |
| <a name="output_topology_mode"></a> [topology\_mode](#output\_topology\_mode) | Connectivity topology represented by the current goal state. |
| <a name="output_virtual_network_ids"></a> [virtual\_network\_ids](#output\_virtual\_network\_ids) | Hub and workload VNet IDs. |
