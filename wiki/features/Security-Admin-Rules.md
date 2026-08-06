# Security admin rules

The workload security admin configuration is separate from workload NSGs and has three deliberately spaced priorities.

| Priority | Action | Direction | Match | Purpose |
|---:|---|---|---|---|
| 100 | `AlwaysAllow` | Inbound | Hub management subnet to workload TCP/22 | Narrow break-glass management path |
| 200 | `Deny` | Inbound | Internet to workload address space | Stop unsolicited Internet ingress centrally |
| 300 | `Deny` | Outbound | Workloads to Internet TCP/445 | Prevent outbound SMB centrally |

`AlwaysAllow` is intentionally narrow because it overrides downstream NSG evaluation. Expanding its source or destination would materially weaken the workload boundary.

The live validation calls `list-effective-security-admin-rule` for each workload VNet and fails if any documented rule is absent. It also uses a probe to confirm TCP/445 remains blocked.

Continue with [Central routing and firewall](Central-Routing-and-Firewall.md).
