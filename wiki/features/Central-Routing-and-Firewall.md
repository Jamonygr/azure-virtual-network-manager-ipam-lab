# Central routing and Azure Firewall

The routing configuration uses `ManagedOnly`, allowing AVNM to create and own the effective route table instead of attaching a separately managed UDR.

| Destination | Next hop | Intent |
|---|---|---|
| `0.0.0.0/0` | Azure Firewall private IP | Inspect Internet egress |
| `10.0.0.0/8` | Azure Firewall private IP | Inspect broad private/east-west traffic |

In mesh mode, a route to the destination workload's allocated prefix is more specific than `/8`, so direct connectivity takes precedence. This preserves firewall egress without forcing mesh traffic through the hub.

Firewall Basic is the default. It receives separate Standard public IP resources for data and management, plus the required `AzureFirewallSubnet` and `AzureFirewallManagementSubnet`. Firewall Standard omits the Basic-only management interface.

Firewall Policy allows Azure platform DNS, controlled HTTP/HTTPS egress, and TCP/8080 between workload ranges for the test service. The lab intentionally does not provide arbitrary outbound ports.
