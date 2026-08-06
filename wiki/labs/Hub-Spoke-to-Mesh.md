# Exercise: hub-spoke to mesh

This exercise shows that connectivity is goal state. The only configuration input changed between the two phases is `topology_mode`.

## Phase 1: hub-spoke

1. Generate or select an SSH public key and set `TF_VAR_admin_ssh_public_key`.
2. Plan and apply `environments/hub-spoke.tfvars` through the manual workflow.
3. Wait for live validation. Confirm both network groups have converged and all three deployment types report success.
4. Inspect the source probe's next hop to the second workload. It should be `VirtualAppliance`.
5. Confirm TCP/8080 reaches the second probe through the permitted firewall path, HTTPS succeeds, and TCP/445 fails.

## Phase 2: mesh

Keep the same state and inputs, but set:

```hcl
topology_mode = "Mesh"
```

The checked-in `mesh.tfvars` also changes the environment label, so use it as a reference rather than as a replacement state file. For a true in-place exercise, copy `hub-spoke.tfvars`, preserve `environment = "hub-spoke"`, and change only `topology_mode`.

Plan again. The connectivity configuration and its deployment trigger should change; IPAM allocations, VNets, Firewall, security rules, and routing intent should remain stable. Apply and allow the policy/deployment polling to converge.

The workload next hop must no longer be `VirtualAppliance`, TCP/8080 must remain reachable, and the effective default route must still reference the firewall private IP.

## Return and teardown

Optionally switch back to `HubAndSpoke` and observe the route change once more. Then run the destroy action with the exact confirmation `DESTROY hub-spoke`.
