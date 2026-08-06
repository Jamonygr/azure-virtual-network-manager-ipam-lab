<div align="center">

# Azure Virtual Network Manager IPAM Lab

**One subscription. IPAM-first addressing. Policy-driven membership. Switchable hub-spoke and mesh goal state.**

[![Static checks](https://github.com/Jamonygr/azure-virtual-network-manager-ipam-lab/actions/workflows/static-checks.yml/badge.svg)](https://github.com/Jamonygr/azure-virtual-network-manager-ipam-lab/actions/workflows/static-checks.yml)
[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.9%2C%20%3C2.0-844FBA?logo=terraform)](https://developer.hashicorp.com/terraform)
[![AzureRM](https://img.shields.io/badge/AzureRM-4.81-0078D4?logo=microsoftazure)](https://registry.terraform.io/providers/hashicorp/azurerm/4.81.0)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

</div>

This hands-on repository builds a production-shaped networking lab around Azure Virtual Network Manager (AVNM). Azure allocates every VNet prefix from hierarchical IPAM pools; Azure Policy continuously maintains network-group membership; AVNM owns connectivity, security admin rules, and managed routing. A single variable changes the connectivity goal state without introducing hand-managed peerings.

> [!WARNING]
> Azure Firewall incurs a meaningful hourly charge even in the `cheap-lab` profile. Repository creation and CI do not deploy Azure resources. Apply only when you are ready to run the exercises, then destroy promptly.

![Architecture overview](docs/images/architecture-overview.svg)

## What this lab proves

- IPAM allocates distinct `/16` VNet prefixes beneath `10.0.0.0/8`; Terraform derives every subnet from the Azure-returned prefix.
- `Microsoft.Network.Data` policies place tagged VNets into `managed-networks` and `workload-networks` groups without static members.
- `topology_mode` selects `HubAndSpoke` or `Mesh`, and the deployment trigger recommits changed goal state.
- Azure Firewall Basic includes its mandatory management subnet and public IP; Standard remains an input option.
- AVNM `ManagedOnly` routing sends `0.0.0.0/0` and `10.0.0.0/8` toward the firewall. More-specific mesh routes win when direct connectivity is enabled.
- Security admin rules always allow narrow hub management SSH, deny unsolicited Internet ingress, and deny outbound SMB/TCP 445.
- Optional private VMs, Azure Run Command, Network Watcher, and eventual-consistency polling validate effective behavior without public VM addresses.

## Repository map

```text
.
├── modules/
│   ├── ipam-pools/       # AzAPI hierarchy: root, hub, workload
│   ├── ipam-vnet/        # AzureRM native pool allocation + derived subnets
│   ├── firewall/         # Basic/Standard firewall and policy
│   ├── avnm/             # Groups, policy, configurations, deployments
│   └── probe-vm/         # Optional private test VM
├── environments/         # cheap-lab, hub-spoke, mesh, standard
├── tests/                # Mocked Terraform, policy fixtures, Go contracts
├── policies/             # Conftest/Rego plan guardrails
├── scripts/              # Local checks, docs, live Azure validation
├── docs/                 # Generated reference and SVG diagrams
└── wiki/                 # Guided chapters and exercises
```

## Profiles

| Profile | Topology | Firewall | Probes | Diagnostics | Best for |
|---|---|---:|---:|---:|---|
| `cheap-lab` | Hub-spoke | Basic | No | No | Control-plane exploration at the lowest practical cost |
| `hub-spoke` | Hub-spoke | Basic | Two | Yes | Central inspection and live route tests |
| `mesh` | Mesh | Basic | Two | Yes | Direct workload connectivity exercise |
| `standard` | Hub-spoke | Standard | Two | Yes | Standard-tier firewall comparison |

## Quick start

Prerequisites: Terraform 1.9+, Azure CLI, an Azure subscription, pre-registered resource providers, and permissions to create subscription policy definitions and assignments. Automatic provider registration is disabled so `terraform plan` stays read-only.

```powershell
az login
$env:ARM_SUBSCRIPTION_ID = az account show --query id -o tsv
terraform init -backend=false
terraform test
terraform plan -var-file environments/cheap-lab.tfvars
```

The probe-enabled profiles also require a public SSH key:

```powershell
$env:TF_VAR_admin_ssh_public_key = Get-Content "$env:USERPROFILE/.ssh/id_ed25519.pub" -Raw
terraform plan -var-file environments/hub-spoke.tfvars
```

For shared state and deployment, configure the protected GitHub environments described in [repository setup](.github/SETUP.md), then manually run the **Azure plan, apply, or destroy** workflow. Pull requests never receive an Azure token.

## Guided path

1. Read [Architecture](wiki/architecture/Architecture.md) and [IPAM pools](wiki/features/IPAM-Pools.md).
2. Apply the `hub-spoke` profile and run [live validation](wiki/testing/Live-Validation.md).
3. Follow [Hub-spoke to mesh](wiki/labs/Hub-Spoke-to-Mesh.md), changing only `topology_mode`.
4. Compare effective next hops and confirm that Internet egress still uses Azure Firewall.
5. Use the guarded destroy workflow and review [cost and teardown](wiki/reference/Cost-and-Teardown.md).

## Quality gates

Run the complete local suite with:

```powershell
./scripts/invoke-pre-commit-check.ps1
```

The suite covers Terraform formatting/init/validation/tests, TFLint, Trivy, Checkov, Gitleaks, Conftest fixtures, terraform-docs drift, Markdown links, actionlint, and Go repository tests. Individual checks can be selected with `-Check`.

## Important IPAM lifecycle note

Treat pool prefixes and allocation sizes as immutable. Current Azure IPAM limitations restrict removing address spaces managed by IPAM and changing pool prefixes while allocations exist. For an address-plan change, destroy the complete lab in dependency order and recreate it; do not attempt an in-place migration in this learning repository.

## Documentation

- [Wiki home](wiki/Home.md)
- [Generated Terraform reference](docs/generated/terraform.md)
- [Traffic-flow diagram](docs/images/traffic-flow.svg)
- [Troubleshooting](wiki/Troubleshooting.md)
- [Security model](SECURITY.md) and [documented exceptions](SECURITY_EXCEPTIONS.md)
- [Contributing](CONTRIBUTING.md)

## References

- [AVNM IPAM pools resource](https://learn.microsoft.com/azure/templates/microsoft.network/networkmanagers/ipampools)
- [Dynamic network-group membership](https://learn.microsoft.com/azure/virtual-network-manager/how-to-define-network-group-membership-azure-policy)
- [AVNM deployments](https://learn.microsoft.com/azure/virtual-network-manager/concept-deployments)
- [Azure Firewall Basic](https://learn.microsoft.com/azure/firewall/deploy-firewall-basic-portal-policy)
- [AVNM limitations](https://learn.microsoft.com/azure/virtual-network-manager/concept-limitations)

Licensed under the [MIT License](LICENSE).
