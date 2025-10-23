variable "aws_region" {
  description = "AWS region to deploy resources"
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

variable "stack_name" {
  description = "Name of the CloudFormation stack"
  type        = string
  default     = "method-integration"
}

variable "provider_name" {
  description = "Name for the provider in Method platform"
  type        = string
  default     = "Production AWS Account"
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
