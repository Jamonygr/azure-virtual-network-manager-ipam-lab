# Contributing

Contributions are welcome through focused pull requests.

1. Create a branch from `main`.
2. Keep IPAM, VNet, Firewall, and AVNM concerns inside their existing modules.
3. Add or update mocked Terraform tests for behavior changes.
4. Update the relevant wiki chapter and regenerate Terraform references.
5. Run `./scripts/invoke-pre-commit-check.ps1`.
6. Open a pull request and explain cost, security, and replacement impact.

Do not commit Terraform state, plan files, credentials, private keys, Azure CLI profiles, or provider binaries. Do not add manual VNet peering resources; connectivity ownership belongs to AVNM.

Changes to pool prefixes or allocation sizes must call out the required full teardown. Changes to `AlwaysAllow` security rules require a narrow source/destination justification. GitHub Actions must be pinned to full commit SHAs and pull-request jobs must remain credential-free.
