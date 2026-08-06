# Security policy

## Reporting a vulnerability

Please use GitHub's private vulnerability reporting feature for this repository. Do not open a public issue containing credentials, tenant details, subscription IDs, Terraform state, or an exploitable security finding.

Include the affected file or workflow, impact, reproduction conditions, and a suggested mitigation when possible. You should receive an acknowledgement within seven days.

## Lab security boundaries

- Pull-request workflows never request an Azure OIDC token.
- Deployment is manual and restricted to protected GitHub environments.
- Probe VMs have private NICs only, SSH keys only, and no password authentication.
- Secrets and private keys are not Terraform outputs.
- Firewall and security admin rules are intentionally narrow for the documented tests.
- State is expected to live in a private Azure Storage container with Azure AD authorization.

This is a learning repository, not a turnkey production landing zone. Review RBAC, logging retention, regional availability, egress destinations, and organizational policy before adapting it to production.
