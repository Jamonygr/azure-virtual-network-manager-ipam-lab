## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.9.0, < 2.0.0 |
| <a name="requirement_azapi"></a> [azapi](#requirement\_azapi) | >= 2.11.0, < 3.0.0 |
| <a name="requirement_time"></a> [time](#requirement\_time) | >= 0.13.0, < 1.0.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_azapi"></a> [azapi](#provider\_azapi) | >= 2.11.0, < 3.0.0 |
| <a name="provider_time"></a> [time](#provider\_time) | >= 0.13.0, < 1.0.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [azapi_resource.hub](https://registry.terraform.io/providers/Azure/azapi/latest/docs/resources/resource) | resource |
| [azapi_resource.root](https://registry.terraform.io/providers/Azure/azapi/latest/docs/resources/resource) | resource |
| [azapi_resource.workload](https://registry.terraform.io/providers/Azure/azapi/latest/docs/resources/resource) | resource |
| [time_sleep.ipam_settle](https://registry.terraform.io/providers/hashicorp/time/latest/docs/resources/sleep) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_hub_pool_name"></a> [hub\_pool\_name](#input\_hub\_pool\_name) | Hub child pool name. | `string` | n/a | yes |
| <a name="input_hub_pool_prefix"></a> [hub\_pool\_prefix](#input\_hub\_pool\_prefix) | Hub child pool IPv4 CIDR. | `string` | n/a | yes |
| <a name="input_location"></a> [location](#input\_location) | Azure region for the pools. | `string` | n/a | yes |
| <a name="input_network_manager_id"></a> [network\_manager\_id](#input\_network\_manager\_id) | Parent Azure Virtual Network Manager resource ID. | `string` | n/a | yes |
| <a name="input_root_pool_name"></a> [root\_pool\_name](#input\_root\_pool\_name) | Root IPAM pool name. | `string` | n/a | yes |
| <a name="input_root_pool_prefix"></a> [root\_pool\_prefix](#input\_root\_pool\_prefix) | Root IPv4 CIDR. | `string` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to IPAM pools. | `map(string)` | `{}` | no |
| <a name="input_workload_pool_name"></a> [workload\_pool\_name](#input\_workload\_pool\_name) | Workload child pool name. | `string` | n/a | yes |
| <a name="input_workload_pool_prefix"></a> [workload\_pool\_prefix](#input\_workload\_pool\_prefix) | Workload child pool IPv4 CIDR. | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_hub_pool_id"></a> [hub\_pool\_id](#output\_hub\_pool\_id) | Hub child pool resource ID. |
| <a name="output_root_pool_id"></a> [root\_pool\_id](#output\_root\_pool\_id) | Root IPAM pool resource ID. |
| <a name="output_workload_pool_id"></a> [workload\_pool\_id](#output\_workload\_pool\_id) | Workload child pool resource ID. |
