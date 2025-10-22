output "stack_set_id" {
  description = "ID of the CloudFormation StackSet"
  value       = aws_cloudformation_stack_set.method_integration.id
}

output "stack_set_arn" {
  description = "ARN of the CloudFormation StackSet"
  value       = aws_cloudformation_stack_set.method_integration.arn
}

output "stack_set_name" {
  description = "Name of the CloudFormation StackSet"
  value       = aws_cloudformation_stack_set.method_integration.name
}

output "stack_instances" {
  description = "List of stack instance IDs (SELF_MANAGED only)"
  value       = var.permission_model == "SELF_MANAGED" ? aws_cloudformation_stack_set_instance.method_integration[*].id : []
}
