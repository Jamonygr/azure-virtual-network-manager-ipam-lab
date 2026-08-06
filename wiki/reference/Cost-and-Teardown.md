# Cost and teardown

Azure Firewall is the dominant lab cost and accrues charges while provisioned, even when idle. Public IPs, Log Analytics ingestion, Network Watcher use, and probe VMs can add smaller charges. Azure pricing varies by region and date; use the Azure pricing calculator before applying.

`cheap-lab` removes probes and diagnostics but retains Firewall Basic because firewall routing is central to the lab. It is cheaper, not free.

## Safe teardown

1. Finish screenshots and live checks.
2. Manually run **Azure plan, apply, or destroy**.
3. Select the same environment/state used for apply.
4. Select `destroy` and enter exactly `DESTROY <environment>`.
5. Approve the protected destroy environment.
6. Confirm the workflow uploaded a state backup, completed Terraform destroy, and found an empty state.

Terraform's dependency graph removes the AVNM deployments before their configurations, policy assignments before groups, VNets before IPAM pools, and child resources before the network manager. This ordering is important because deployed AVNM goal state and IPAM allocations otherwise block parent deletion.

If a destroy is interrupted, rerun the same guarded operation. Do not manually delete the IPAM pool first.
