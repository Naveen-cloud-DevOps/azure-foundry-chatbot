data "azapi_client_config" "current" {}

locals {
  resource_group_id = "/subscriptions/${data.azapi_client_config.current.subscription_id}/resourceGroups/${var.resource_group_name}"
  api_version       = "2025-06-01"
}

# 1. Foundry resource (kind AIServices, with project management turned on)
resource "azapi_resource" "foundry" {
  type      = "Microsoft.CognitiveServices/accounts@${local.api_version}"
  name      = var.foundry_name
  parent_id = local.resource_group_id
  location  = var.location

  identity {
    type = "SystemAssigned"
  }

  body = {
    kind = "AIServices"
    sku  = { name = "S0" }
    properties = {
      customSubDomainName    = var.foundry_name
      allowProjectManagement = true
      publicNetworkAccess    = "Enabled"
      disableLocalAuth       = false # keep API keys on: the lab role cannot assign RBAC roles
    }
  }

  response_export_values = ["properties.endpoint", "properties.endpoints"]
}

# 2. Foundry project inside the resource
resource "azapi_resource" "project" {
  type      = "Microsoft.CognitiveServices/accounts/projects@${local.api_version}"
  name      = var.project_name
  parent_id = azapi_resource.foundry.id
  location  = var.location

  identity {
    type = "SystemAssigned"
  }

  body = {
    properties = {
      displayName = var.project_name
      description = "Chatbot lab project"
    }
  }

  response_export_values = ["properties.endpoints"]
}

# A new resource keeps provisioning for a short while; deploying a model too early fails with
# "Another operation is being performed on the parent resource".
resource "time_sleep" "after_foundry" {
  depends_on      = [azapi_resource.project]
  create_duration = "60s"
}

# 3. Model deployment
resource "azapi_resource" "deployment" {
  type      = "Microsoft.CognitiveServices/accounts/deployments@${local.api_version}"
  name      = var.deployment_name
  parent_id = azapi_resource.foundry.id

  body = {
    sku = {
      name     = "GlobalStandard"
      capacity = var.capacity
    }
    properties = {
      model = {
        format  = "OpenAI"
        name    = var.model_name
        version = var.model_version
      }
      versionUpgradeOption = "OnceNewDefaultVersionAvailable"
    }
  }

  depends_on = [time_sleep.after_foundry]
}

# 4. API key (read-only action; nothing is changed)
resource "azapi_resource_action" "keys" {
  type                             = "Microsoft.CognitiveServices/accounts@${local.api_version}"
  resource_id                      = azapi_resource.foundry.id
  action                           = "listKeys"
  method                           = "POST"
  sensitive_response_export_values = ["key1"]
  depends_on                       = [azapi_resource.deployment]
}

locals {
  openai_endpoint = "https://${var.foundry_name}.openai.azure.com"
  api_key         = azapi_resource_action.keys.sensitive_output.key1
}

# 5. The chatbot's .env (written locally, never committed)
resource "local_sensitive_file" "chatbot_env" {
  count    = var.chatbot_env_path == "" ? 0 : 1
  filename = var.chatbot_env_path
  content  = <<-EOT
    FOUNDRY_ENDPOINT=${local.openai_endpoint}
    FOUNDRY_API_KEY=${local.api_key}
    FOUNDRY_DEPLOYMENT=${var.deployment_name}
    FOUNDRY_API_VERSION=2025-04-01-preview
    PORT=8000
  EOT
}
