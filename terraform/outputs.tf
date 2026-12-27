output "foundry_resource_id" {
  value = azapi_resource.foundry.id
}

output "openai_endpoint" {
  description = "Endpoint the chatbot uses (Keys and Endpoint > OpenAI tab > Language APIs)."
  value       = "${local.openai_endpoint}/"
}

output "project_endpoint" {
  value = try(azapi_resource.project.output.properties.endpoints["AI Foundry API"], null)
}

output "chat_completions_url" {
  value = "${local.openai_endpoint}/openai/deployments/${var.deployment_name}/chat/completions?api-version=2025-04-01-preview"
}

output "deployment_name" {
  value = azapi_resource.deployment.name
}

output "api_key" {
  description = "Read with: terraform output -raw api_key"
  value       = local.api_key
  sensitive   = true
}
