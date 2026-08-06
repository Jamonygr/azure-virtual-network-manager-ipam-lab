# Connectivity

`topology_mode` accepts exactly two values.

## HubAndSpoke

- The hub VNet is declared explicitly in the connectivity configuration.
- The workload group uses `group_connectivity = "None"`, so workloads do not receive direct spoke-to-spoke connectivity.
- The managed `10.0.0.0/8` route sends non-local workload traffic to Azure Firewall for inspection.

## Mesh

- The managed group uses `group_connectivity = "DirectlyConnected"`.
- The configuration has no hub block.
- AVNM contributes more-specific connectivity routes between member VNets. Those routes win over the broad `10.0.0.0/8` firewall route, while `0.0.0.0/0` still points to the firewall.

The connectivity deployment trigger hashes topology, hub, and group IDs. A mode change therefore creates a new configuration identity and recommits the regional goal state. It does not create manual peerings.

![Traffic flow](../../docs/images/traffic-flow.svg)

Continue with [Security admin rules](Security-Admin-Rules.md).
