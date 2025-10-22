resource "aws_cloudformation_stack" "method_integration" {
  name = var.stack_name

  template_body = file("${path.module}/../../cloudformation/method-integration.yaml")

  parameters = {
    MethodClientId       = var.method_client_id
    MethodClientSecret   = var.method_client_secret
    MethodDomain         = var.method_domain
    ProviderName         = var.provider_name
    IAMRoleName          = var.iam_role_name
    MethodAWSAccountId   = var.method_aws_account_id
  }

  capabilities = ["CAPABILITY_NAMED_IAM"]

  tags = var.tags
}
