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
  # Configure your AWS credentials via environment variables, AWS CLI, or other methods
}

# Method AWS Integration - Single Account Deployment
module "method_integration" {
  source = "../../../terraform/single-account"

  # Required: Method Platform Credentials
  method_client_id     = var.method_client_id
  method_client_secret = var.method_client_secret
  method_domain        = var.method_domain

  # Optional: Customize the deployment
  stack_name            = var.stack_name
  provider_name         = var.provider_name
  iam_role_name         = var.iam_role_name
  method_aws_account_id = var.method_aws_account_id

  # Optional: Add tags
  tags = {
    Environment = var.environment
    ManagedBy   = "terraform"
    Project     = "method-security-integration"
  }
}

# Outputs
output "role_arn" {
  description = "ARN of the Method Integration Role"
  value       = module.method_integration.method_integration_role_arn
}

output "external_id" {
  description = "External ID for cross-account access (sensitive)"
  value       = module.method_integration.external_id
  sensitive   = true
}

output "provider_id" {
  description = "Provider ID assigned by Method platform"
  value       = module.method_integration.provider_id
}

output "provider_name" {
  description = "Provider name in Method platform"
  value       = module.method_integration.provider_name
}

output "role_name" {
  description = "Name of the IAM role"
  value       = module.method_integration.role_name
}

output "method_aws_account_id" {
  description = "Method AWS Account ID used in the role trust policy"
  value       = module.method_integration.method_aws_account_id
}
