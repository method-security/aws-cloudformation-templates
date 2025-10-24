output "method_integration_role_arn" {
  description = "ARN of the Method Integration Role"
  value       = aws_cloudformation_stack.method_integration.outputs["MethodIntegrationRoleArn"]
}

output "external_id" {
  description = "External ID for cross-account access from Method platform"
  value       = aws_cloudformation_stack.method_integration.outputs["ExternalId"]
  sensitive   = true
}

output "provider_id" {
  description = "Provider ID assigned by Method platform"
  value       = aws_cloudformation_stack.method_integration.outputs["ProviderId"]
}

output "provider_name" {
  description = "Provider name registered with Method platform"
  value       = aws_cloudformation_stack.method_integration.outputs["ProviderName"]
}

output "role_name" {
  description = "Name of the Method Integration Role"
  value       = aws_cloudformation_stack.method_integration.outputs["RoleName"]
}

output "stack_id" {
  description = "ID of the CloudFormation stack"
  value       = aws_cloudformation_stack.method_integration.id
}

output "method_aws_account_id" {
  description = "Method AWS Account ID used in the role trust policy"
  value       = var.method_aws_account_id
}
