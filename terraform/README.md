# Azure AI Foundry chatbot with Terraform

Creates, in an existing resource group:

| # | Resource | Terraform address |
|---|----------|-------------------|
| 1 | Foundry resource (kind `AIServices`, project management on, API keys on) | `azapi_resource.foundry` |
| 2 | Foundry project `lab-project` | `azapi_resource.project` |
| 3 | 60-second wait (a new resource refuses deployments while it is still provisioning) | `time_sleep.after_foundry` |
| 4 | Model deployment `gpt-5-mini` 2025-08-07, Global Standard, capacity 1 | `azapi_resource.deployment` |
| 5 | Key lookup (`listKeys`, read-only) | `azapi_resource_action.keys` |
| 6 | The chatbot's `../chatbot/.env` | `local_sensitive_file.chatbot_env` |

Tested end to end on 27 Dec 2026 in a Real Hands-On Labs sandbox: `apply` took about 3 minutes, and the chatbot answered from the new deployment.

## Prerequisites

- Terraform 1.6 or newer: `winget install -e --id Hashicorp.Terraform`
- The lab's **Application Client ID**, **Secret**, and the subscription ID and resource group name from its Sandbox URL

## Run it (PowerShell)

```powershell
cd C:\Users\venka\Downloads\azure\terraform

# 1. Credentials as environment variables (never in files)
$env:ARM_CLIENT_ID       = "<Application Client ID>"
$env:ARM_CLIENT_SECRET   = "<Secret>"
$env:ARM_TENANT_ID       = "realhandsonlabs.com"
$env:ARM_SUBSCRIPTION_ID = "<subscription id from the Sandbox URL>"

# 2. Settings
Copy-Item terraform.tfvars.example terraform.tfvars
notepad terraform.tfvars   # set resource_group_name and a unique foundry_name

# 3. Deploy
terraform init
terraform plan
terraform apply            # type yes

# 4. Run the chatbot (the .env was written by step 3)
python ..\chatbot\app.py   # then open http://localhost:8000
```

Useful outputs:

```powershell
terraform output chat_completions_url
terraform output -raw api_key      # the key; keep it private
```

## Remove everything

```powershell
terraform destroy          # type yes
```

## Lab notes

- **Existing resource group only.** The lab role works inside its one resource group, so the config takes its name instead of creating a group.
- **Allowed models.** A lab policy denies every model except `gpt-5-mini`, `gpt-4o-mini`, `gpt-4`, `gpt-4-32k`, `gpt-35-turbo`, `gpt-35-turbo-16k`, `text-embedding-3-small` and `gpt-5.6-terra`. `gpt-4o-mini` 2024-07-18 is retiring and refuses new deployments.
- **Capacity 1 = 1 request per minute.** Space test messages about a minute apart, or raise `capacity`.
- **API keys, not RBAC.** The lab role cannot assign roles, so `disableLocalAuth` stays `false` and the chatbot uses a key.
- **New sandbox = new state.** Each sandbox is deleted at shutdown. Before the next run, delete `terraform.tfstate*` (the old resources no longer exist), then set the new credentials and `resource_group_name`.
- **Why azapi.** The `azapi` provider sets `allowProjectManagement` and creates Foundry projects directly with the Azure REST API (`2025-06-01`), and it does not try to register resource providers, which the lab role is not allowed to do.
