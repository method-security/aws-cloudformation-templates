variable "stack_set_name" {
  description = "Name of the CloudFormation StackSet"
  type        = string
  default     = "method-integration-stackset"
}

variable "method_client_id" {
  description = "OAuth2 Client ID for the Method platform (obtain from Method dashboard)"
  type        = string
  sensitive   = true
}

variable "method_client_secret" {
  description = "OAuth2 Client Secret for the Method platform (obtain from Method dashboard)"
  type        = string
  sensitive   = true
}

variable "method_domain" {
  description = "Domain for the Method platform (e.g., dev.method.delivery)"
  type        = string
}

variable "provider_name" {
  description = "Name for the provider in Method platform (leave empty for default per-account name)"
  type        = string
  default     = ""
}

variable "iam_role_name" {
  description = "Customize the name of IAM role for Method AWS integration"
  type        = string
  default     = "MethodIntegrationRole"
}

variable "method_aws_account_id" {
  description = "Method's AWS Account ID that will assume this role"
  type        = string
  default     = "340350203523"
}

variable "permission_model" {
  description = "Permission model for the StackSet: SERVICE_MANAGED (for AWS Organizations) or SELF_MANAGED"
  type        = string
  default     = "SERVICE_MANAGED"
  validation {
    condition     = contains(["SERVICE_MANAGED", "SELF_MANAGED"], var.permission_model)
    error_message = "Permission model must be either SERVICE_MANAGED or SELF_MANAGED."
  }
}

variable "target_accounts" {
  description = "List of AWS account IDs to deploy to (used with SELF_MANAGED permission model)"
  type        = list(string)
  default     = []
}

variable "target_regions" {
  description = "List of AWS regions to deploy the StackSet to"
  type        = list(string)
  default     = ["us-east-1"]
}

variable "organizational_unit_ids" {
  description = "List of organizational unit IDs to deploy to (used with SERVICE_MANAGED permission model)"
  type        = list(string)
  default     = []
}

variable "deploy_to_organizational_units" {
  description = "Whether to deploy to specific organizational units (SERVICE_MANAGED only). Must set this to true to deploy to OUs listed in organizational_unit_ids"
  type        = bool
  default     = false
}

variable "deploy_to_organization" {
  description = "Whether to deploy to the entire organization (SERVICE_MANAGED only)"
  type        = bool
  default     = false
}

variable "auto_deployment_enabled" {
  description = "Enable automatic deployment to new accounts in the organization (SERVICE_MANAGED only)"
  type        = bool
  default     = true
}

variable "retain_stacks_on_account_removal" {
  description = "Retain stacks when accounts are removed from the organization (SERVICE_MANAGED only)"
  type        = bool
  default     = false
}

variable "configure_operation_preferences" {
  description = "Whether to configure operation preferences for the StackSet"
  type        = bool
  default     = true
}

variable "failure_tolerance_count" {
  description = "Number of accounts per region for which stack operation can fail before stopping"
  type        = number
  default     = 0
}

variable "max_concurrent_count" {
  description = "Maximum number of accounts in which to perform operations at one time"
  type        = number
  default     = 1
}

variable "region_concurrency_type" {
  description = "Concurrency type for regions: SEQUENTIAL or PARALLEL"
  type        = string
  default     = "SEQUENTIAL"
  validation {
    condition     = contains(["SEQUENTIAL", "PARALLEL"], var.region_concurrency_type)
    error_message = "Region concurrency type must be either SEQUENTIAL or PARALLEL."
  }
}

variable "tags" {
  description = "Tags to apply to the CloudFormation StackSet"
  type        = map(string)
  default     = {}
}
