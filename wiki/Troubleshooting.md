# Troubleshooting

## A VNet is missing from a dynamic group

Confirm the VNet has `avnm-managed=true`; workloads also need `avnm-role=workload`. Check the subscription policy assignment scope and RBAC. Policy membership is eventually consistent, so wait for the live script's polling window before treating it as a failure.

## The deployment succeeded but effective configuration is empty

A deployment commit and per-VNet goal-state convergence are separate stages. Verify membership first, then use `az network manager list-effective-connectivity-config` and `list-effective-security-admin-rule` for the VNet.

## Firewall Basic fails to provision

Do not rename `AzureFirewallSubnet` or `AzureFirewallManagementSubnet`. Both derived prefixes are `/26`, and both public IP resources use the Standard SKU. Basic needs the separate management IP configuration.

## Probe HTTPS fails

Inspect the NIC's effective route table for `0.0.0.0/0` with the firewall private IP, then check Firewall Policy and DNS reachability to `168.63.129.16`. Allow time for the routing deployment to converge.

## Mesh traffic still shows VirtualAppliance

Confirm the effective connectivity configuration reports `Mesh`, the managed group contains both workload VNets, and the second workload's prefix has a more-specific effective route. A topology mode change must be applied; editing a tfvars file alone changes nothing in Azure.

## IPAM pool update or deletion fails

Destroy all VNets allocated from the pool before deleting child pools, then delete the root pool and network manager. Treat address-plan changes as a full teardown/recreate operation.
