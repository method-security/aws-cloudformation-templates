variable "stack_name" {
  description = "Name of the CloudFormation stack"
  type        = string
  default     = "method-integration"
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
  description = "Domain for the Method platform (e.g., foo.method.delivery)"
  type        = string
}

variable "provider_name" {
  description = "Name for the provider in Method platform"
  type        = string
  default     = "Method AWS Integration"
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

variable "tags" {
  description = "Tags to apply to the CloudFormation stack"
  type        = map(string)
  default     = {}
}
