# Architecture

The lab separates address management, group discovery, and deployed network intent. This distinction is the main lesson: a VNet receives address space from IPAM, becomes a member through policy, and then receives connectivity, security, and routing configurations through regional deployments.

![Architecture](../../docs/images/architecture-overview.svg)

## Resource hierarchy

```text
Azure subscription
├── Azure Virtual Network Manager
│   ├── IPAM root pool 10.0.0.0/8
│   │   ├── hub pool 10.0.0.0/12
│   │   └── workload pool 10.16.0.0/12
│   ├── managed-networks group
│   ├── workload-networks group
│   ├── connectivity configuration + deployment
│   ├── security admin configuration + deployment
│   └── routing configuration + deployment
├── hub VNet
│   ├── AzureFirewallSubnet
│   ├── AzureFirewallManagementSubnet
│   ├── ManagementSubnet
│   └── Azure Firewall + Firewall Policy
└── workload VNets (two or more)
    └── WorkloadSubnet + optional private probe
```

Terraform creates no VNet peering resources. AVNM creates and reconciles the connectivity goal state. This prevents two owners from competing over the same peering.

The environment is IPv4-only, single-region, and single-subscription by design. Multi-region connectivity, IPv6, management-group scope, and cross-tenant network groups are good follow-on exercises, but they are intentionally outside this repository's blast radius.
