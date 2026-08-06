# Repository and Azure setup

Static checks need no Azure credentials. The manual deployment workflow uses GitHub OIDC and expects the following repository environment secrets:

| Secret | Purpose |
|---|---|
| `AZURE_CLIENT_ID` | Federated deployment application's client ID |
| `AZURE_TENANT_ID` | Microsoft Entra tenant ID |
| `AZURE_SUBSCRIPTION_ID` | Target lab subscription |
| `TF_STATE_RESOURCE_GROUP` | Existing Terraform state resource group |
| `TF_STATE_STORAGE_ACCOUNT` | Existing state storage account |
| `TF_STATE_CONTAINER` | Existing private blob container |

Create GitHub environments named `cheap-lab`, `hub-spoke`, `mesh`, and `standard`, plus matching `-apply` and `-destroy` environments. Require reviewers on apply and destroy environments. Restrict all deployment environments to `main`.

The federated identity needs enough Azure RBAC to manage the resources in this lab and blob data access to the state container. Scope it to the lab subscription; do not create a client secret.

AzureRM automatic resource-provider registration is disabled so that planning cannot mutate the subscription. Register the required namespaces once through your platform process before applying: `Microsoft.Network`, `Microsoft.Compute`, `Microsoft.Insights`, `Microsoft.OperationalInsights`, and `Microsoft.PolicyInsights`.

The workflow never runs on a pull request. Run **Azure plan, apply, or destroy** manually, choose a profile, and approve the protected environment. Destroy additionally requires the exact text `DESTROY <environment>`.
