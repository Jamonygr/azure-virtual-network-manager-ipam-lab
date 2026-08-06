# Dynamic network groups

Two subscription-scoped custom policies use mode `Microsoft.Network.Data` and effect `addToNetworkGroup`:

| Group | Policy condition | Members by default |
|---|---|---|
| `managed-networks` | `avnm-managed=true` | Hub, app, and data VNets |
| `workload-networks` | `avnm-role=workload` | App and data VNets |

Membership is tag-driven; there are no static group members. Adding a workload name creates a tagged VNet that policy can discover without editing the AVNM module.

Azure Policy evaluation and AVNM goal-state application are eventually consistent. A successful Terraform apply proves the policy and deployment requests were accepted, not that every VNet already exposes effective configuration. The live script polls Resource Graph membership records and then calls the AVNM effective-configuration APIs.

Continue with [Connectivity](Connectivity.md).
