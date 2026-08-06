# Inputs and outputs

Use the [generated Terraform reference](../../docs/generated/terraform.md) for the authoritative type, default, required, and sensitivity tables.

The primary behavioral inputs are:

- `topology_mode`: `HubAndSpoke` or `Mesh`.
- `workload_names`: at least two stable workload names.
- `ipam_*_prefix` and `*_vnet_prefix_length`: immutable address-plan inputs.
- `firewall_sku_tier`: `Basic` or `Standard`.
- `deploy_test_vms` and `admin_ssh_public_key`: private probe controls.
- `enable_diagnostics`: AVNM and Firewall logs to Log Analytics.

Outputs expose resource IDs, allocated prefixes, effective topology metadata, firewall addresses, and optional probe private addresses/resource IDs. No password, client secret, private key, or Terraform state is an output.
