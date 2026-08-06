# Live validation

Terraform tests are mocked and create no Azure resources. Live validation is intentionally separate and runs only after an approved apply.

```powershell
./scripts/invoke-live-validation.ps1 -ExpectedTopology HubAndSpoke
```

For a profile without probes:

```powershell
./scripts/invoke-live-validation.ps1 -ExpectedTopology HubAndSpoke -SkipTrafficTests
```

## What the script checks

1. IPAM returned unique VNet prefixes.
2. Pools, groups, and configurations exist.
3. Connectivity, SecurityAdmin, and Routing deployment status reaches `Succeeded`.
4. Azure Resource Graph shows every VNet in `managed-networks` and each workload in `workload-networks`.
5. Connectivity is effective on all VNets; the three security admin rules are effective on workloads.
6. Network Watcher reports the expected workload next hop and reachable TCP/8080.
7. Effective NIC routes expose `0.0.0.0/0` and `10.0.0.0/8` through the firewall.
8. Azure Run Command confirms HTTPS succeeds and TCP/445 is blocked.

The polling defaults to 30 minutes with a 30-second interval because dynamic policy membership and AVNM deployments are eventually consistent. Tune `-TimeoutMinutes` and `-PollSeconds` if the subscription has a slow policy evaluation cycle.

The probe VMs have no public IP and accept no password authentication. Tests execute through Azure control-plane services.
