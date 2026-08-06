# CI/CD and OIDC

The repository has two workflow trust zones.

## Static checks

Pushes and pull requests run formatting, backend-free initialization, validation, mocked tests, linters, security scanners, policy fixtures, documentation drift, link checks, actionlint, and Go tests. This workflow has read-only contents permission and no Azure token.

## Manual Azure workflow

Plan, apply, and destroy require `workflow_dispatch` on `main`. Authentication uses a Microsoft Entra workload identity federation subject for the selected GitHub environment; no Azure client secret is stored.

Plan uploads a one-day saved-plan artifact. Apply downloads that exact plan, runs live checks, and requires a second plan to return exit code zero. Probe profiles generate an ephemeral SSH key; only its public half is carried in the plan artifact.

Destroy requires a protected `-destroy` environment and exact `DESTROY <environment>` input. It backs up state to a seven-day workflow artifact, destroys through Terraform's dependency graph, and verifies that the resulting state is empty.

See [repository setup](../../.github/SETUP.md) for secret and environment names.
