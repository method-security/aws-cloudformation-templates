variable "aws_region" {
  description = "AWS region to deploy StackSet from (typically us-east-1 for management account)"
  type        = string
  default     = "us-east-1"
}

variable "method_client_id" {
  description = "OAuth2 Client ID for the Method platform"
  type        = string
  sensitive   = true
}

variable "method_client_secret" {
  description = "OAuth2 Client Secret for the Method platform"
  type        = string
  sensitive   = true
}

variable "method_domain" {
  description = "Domain for the Method platform (e.g., foo.method.delivery)"
  type        = string
}

variable "stack_set_name" {
  description = "Name of the CloudFormation StackSet"
  type        = string
  default     = "method-integration-stackset"
}

variable "permission_model" {
  description = "Permission model: SERVICE_MANAGED (AWS Organizations) or SELF_MANAGED"
  type        = string
  default     = "SERVICE_MANAGED"
}

variable "organizational_unit_ids" {
  description = "List of OU IDs to deploy to (SERVICE_MANAGED only)"
  type        = list(string)
  default     = []
}

variable "deploy_to_organizational_units" {
  description = "Enable deployment to specific OUs (SERVICE_MANAGED only). Set to true to deploy to OUs in organizational_unit_ids"
  type        = bool
  default     = false
}

variable "deploy_to_organization" {
  description = "Deploy to entire organization (SERVICE_MANAGED only)"
  type        = bool
  default     = false
}

variable "auto_deployment_enabled" {
  description = "Auto-deploy to new accounts (SERVICE_MANAGED only)"
  type        = bool
  default     = true
}

variable "retain_stacks_on_account_removal" {
  description = "Retain stacks when accounts are removed from org (SERVICE_MANAGED only)"
  type        = bool
  default     = false
}

variable "target_accounts" {
  description = "List of AWS account IDs to deploy to (SELF_MANAGED only)"
  type        = list(string)
  default     = []
}

variable "target_regions" {
  description = "List of AWS regions to deploy to"
  type        = list(string)
  default     = ["us-east-1"]
}

variable "failure_tolerance_count" {
  description = "Number of accounts that can fail before stopping deployment"
  type        = number
  default     = 1
}

variable "max_concurrent_count" {
  description = "Maximum number of concurrent deployments"
  type        = number
  default     = 5
}

variable "region_concurrency_type" {
  description = "Region concurrency: SEQUENTIAL or PARALLEL"
  type        = string
  default     = "SEQUENTIAL"
}

variable "provider_name" {
  description = "Name for the provider in Method platform (empty = auto-generated per account)"
  type        = string
  default     = ""
}

variable "iam_role_name" {
  description = "Name of the IAM role for Method integration"
  type        = string
  default     = "MethodIntegrationRole"
}

variable "environment" {
  description = "Environment name for tagging"
  type        = string
  default     = "production"
}

variable "method_aws_account_id" {
  description = "Method's AWS Account ID that will assume this role"
  type        = string
  default     = "340350203523"
}
