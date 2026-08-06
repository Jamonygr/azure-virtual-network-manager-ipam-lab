# Security scanner exceptions

Three Checkov rules are suppressed with explicit lab-scoped rationale:

| Rule | Scope | Rationale | Removal condition |
|---|---|---|---|
| `CKV_AZURE_220` | Firewall Policy | IDPS prevention mode requires Firewall Premium, while this lab deliberately supports only Basic and Standard | Remove if a Premium profile is introduced |
| `CKV_AZURE_50` | Private probe VMs | Azure Run Command needs VM agent extension operations for control-plane-only testing | Remove if probes and Run Command are removed |
| `CKV2_AZURE_31` | VNet subnets | Azure Firewall subnets cannot carry NSGs; workload probes use NIC NSGs and the lab demonstrates centrally applied AVNM security admin rules | Replace with per-subnet suppression if the shared VNet module is split |

The lab does contain deliberate design choices that deserve review even when a scanner does not flag them:

| Choice | Scope | Rationale | Production guidance |
|---|---|---|---|
| HTTP/HTTPS destinations use `*` | Firewall Policy | Demonstrates controlled ports and live public HTTPS egress without depending on one FQDN | Replace with approved FQDNs, web categories, or explicit destinations |
| Threat intelligence uses `Deny` | Azure Firewall | Blocks traffic identified by Microsoft threat intelligence | Validate organizational incident and exception processes |
| Diagnostics are optional | `cheap-lab` | Reduces short-lived lab cost | Enable centralized diagnostics and retention in production |
| Boot diagnostics use managed storage | Probe VMs | Avoids a lab storage account and credential surface | Align with enterprise VM observability standards |
| Broad `10.0.0.0/8` managed route | Workload VNets | Makes central inspection and mesh longest-prefix behavior visible | Use an approved enterprise address plan and document route precedence |

Any future `.trivyignore.yaml` or Checkov skip must name the rule here, explain the affected resource, and include conditions for removing the exception.
