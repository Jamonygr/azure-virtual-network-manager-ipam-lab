# Lab wiki

This wiki turns the Terraform into a guided Azure networking exercise. Start with architecture, learn each control plane independently, then switch an applied environment from hub-spoke to mesh and inspect the resulting effective routes.

## Learning path

1. [Architecture](architecture/Architecture.md)
2. [IPAM pools](features/IPAM-Pools.md)
3. [Dynamic network groups](features/Dynamic-Network-Groups.md)
4. [Connectivity](features/Connectivity.md)
5. [Security admin rules](features/Security-Admin-Rules.md)
6. [Central routing and firewall](features/Central-Routing-and-Firewall.md)
7. [Hub-spoke to mesh exercise](labs/Hub-Spoke-to-Mesh.md)
8. [Live validation](testing/Live-Validation.md)

Use [Inputs and outputs](reference/Inputs-and-Outputs.md) as the configuration reference. Before deploying, read [Cost and teardown](reference/Cost-and-Teardown.md) and [CI/CD and OIDC](reference/CI-CD-and-OIDC.md). If Azure has not converged yet, see [Troubleshooting](Troubleshooting.md).
