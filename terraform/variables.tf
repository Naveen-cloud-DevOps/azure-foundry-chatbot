variable "resource_group_name" {
  description = "Existing resource group to deploy into (the lab sandbox's group; the lab role cannot create new groups)."
  type        = string
}

variable "location" {
  description = "Azure region for the Foundry resource and project."
  type        = string
  default     = "eastus"
}

variable "foundry_name" {
  description = "Foundry resource name. Globally unique, lowercase; also the endpoint subdomain."
  type        = string
}

variable "project_name" {
  description = "Foundry project name."
  type        = string
  default     = "lab-project"
}

variable "deployment_name" {
  description = "Model deployment name the chatbot calls."
  type        = string
  default     = "gpt-5-mini"
}

variable "model_name" {
  description = "Model to deploy. The lab policy allows only: gpt-5-mini, gpt-4o-mini, gpt-4, gpt-4-32k, gpt-35-turbo, gpt-35-turbo-16k, text-embedding-3-small, gpt-5.6-terra."
  type        = string
  default     = "gpt-5-mini"
}

variable "model_version" {
  description = "Model version."
  type        = string
  default     = "2025-08-07"
}

variable "capacity" {
  description = "Deployment capacity in units of 1,000 tokens per minute. 1 = 1,000 TPM and 1 request per minute."
  type        = number
  default     = 1
}

variable "chatbot_env_path" {
  description = "Where to write the chatbot's .env file. Empty string = do not write it."
  type        = string
  default     = "../chatbot/.env"
}
