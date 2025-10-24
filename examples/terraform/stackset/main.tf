terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 4.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
  # Must be configured with management account credentials
}

# Method AWS Integration - StackSet Deployment (Organization-wide)
module "method_integration_stackset" {
  source = "../../../terraform/stackset"

  # Required: Method Platform Credentials
  method_client_id     = var.method_client_id
  method_client_secret = var.method_client_secret
  method_domain        = var.method_domain

  # Deployment Configuration
  stack_set_name        = var.stack_set_name
  permission_model      = var.permission_model
  method_aws_account_id = var.method_aws_account_id

  # For SERVICE_MANAGED (AWS Organizations)
  organizational_unit_ids          = var.organizational_unit_ids
  deploy_to_organizational_units   = var.deploy_to_organizational_units
  deploy_to_organization           = var.deploy_to_organization
  auto_deployment_enabled          = var.auto_deployment_enabled
  retain_stacks_on_account_removal = var.retain_stacks_on_account_removal

  # For SELF_MANAGED
  target_accounts = var.target_accounts

  # Deployment targets
  target_regions = var.target_regions

  # Operation preferences
  failure_tolerance_count = var.failure_tolerance_count
  max_concurrent_count    = var.max_concurrent_count
  region_concurrency_type = var.region_concurrency_type

  # Optional: Customization
  provider_name = var.provider_name
  iam_role_name = var.iam_role_name

  # Tags
  tags = {
    Environment = var.environment
    ManagedBy   = "terraform"
    Project     = "method-security-integration"
  }
}

# Outputs
output "stack_set_id" {
  description = "ID of the CloudFormation StackSet"
  value       = module.method_integration_stackset.stack_set_id
}

output "stack_set_arn" {
  description = "ARN of the CloudFormation StackSet"
  value       = module.method_integration_stackset.stack_set_arn
}

output "stack_set_name" {
  description = "Name of the CloudFormation StackSet"
  value       = module.method_integration_stackset.stack_set_name
}
