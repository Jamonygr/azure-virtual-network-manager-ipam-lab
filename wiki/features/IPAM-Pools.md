# IPAM pools

The `ipam-pools` module uses AzAPI because the pool resource is pinned to `Microsoft.Network/networkManagers/ipamPools@2025-05-01`. The `ipam-vnet` module then uses AzureRM's native `ip_address_pool` block. This deliberately demonstrates how previewing/newer resource surfaces and strongly typed provider resources can coexist.

## Default hierarchy

| Pool | Prefix | Purpose |
|---|---|---|
| Root | `10.0.0.0/8` | Lab-wide private address plan |
| Hub | `10.0.0.0/12` | Hub VNet allocation |
| Workload | `10.16.0.0/12` | Two or more workload allocations |

Each VNet asks for a number of addresses calculated from its prefix length. The default `/16` request is 65,536 addresses. Azure chooses a nonoverlapping prefix and returns it through `allocated_ip_address_prefixes`; only then does Terraform calculate subnets with `cidrsubnet`.

Root checks reject child pools outside the root, overlapping child pools, and VNet allocation lengths that cannot fit their child pool. Inputs are IPv4-only.

## Lifecycle constraint

Pool prefixes and allocation lengths should be treated as immutable. Azure restricts detaching IPAM-managed address spaces and editing pools that have allocations. Use the guarded full teardown before changing the address plan.

Continue with [Dynamic network groups](Dynamic-Network-Groups.md).
