# Validation: Ensure only one deployment target type is selected
locals {
  both_deploy_types_enabled = var.deploy_to_organization && var.deploy_to_organizational_units
}

resource "terraform_data" "deployment_target_validation" {
  lifecycle {
    precondition {
      condition     = !local.both_deploy_types_enabled
      error_message = "Cannot set both 'deploy_to_organization' and 'deploy_to_organizational_units' to true. Choose one deployment target type."
    }
    precondition {
      condition     = !var.deploy_to_organizational_units || length(var.organizational_unit_ids) > 0
      error_message = "When 'deploy_to_organizational_units' is true, 'organizational_unit_ids' must not be empty."
    }
  }
}

resource "aws_cloudformation_stack_set" "method_integration" {
  name             = var.stack_set_name
  description      = "Method AWS Integration StackSet - Deploy to multiple accounts in an organization"
  permission_model = var.permission_model

  template_body = file("${path.module}/../../cloudformation/method-stackset-template.yaml")

  depends_on = [terraform_data.deployment_target_validation]

  parameters = {
    MethodClientId     = var.method_client_id
    MethodClientSecret = var.method_client_secret
    MethodDomain       = var.method_domain
    ProviderName       = var.provider_name
    IAMRoleName        = var.iam_role_name
    MethodAWSAccountId = var.method_aws_account_id
  }

  capabilities = ["CAPABILITY_NAMED_IAM"]

  tags = var.tags

  # Enable automatic deployments for SERVICE_MANAGED permission model
  dynamic "auto_deployment" {
    for_each = var.permission_model == "SERVICE_MANAGED" ? [1] : []
    content {
      enabled                          = var.auto_deployment_enabled
      retain_stacks_on_account_removal = var.retain_stacks_on_account_removal
    }
  }

  # Required for SERVICE_MANAGED permission model
  dynamic "operation_preferences" {
    for_each = var.configure_operation_preferences ? [1] : []
    content {
      failure_tolerance_count = var.failure_tolerance_count
      max_concurrent_count    = var.max_concurrent_count
      region_concurrency_type = var.region_concurrency_type
    }
  }

  lifecycle {
    ignore_changes = [
      # Ignore changes to administration_role_arn as it's only used for SELF_MANAGED
      administration_role_arn,
    ]
  }
}

resource "aws_cloudformation_stack_set_instance" "method_integration" {
  count = length(var.target_accounts) > 0 && var.permission_model == "SELF_MANAGED" ? length(var.target_accounts) * length(var.target_regions) : 0

  stack_set_name = aws_cloudformation_stack_set.method_integration.name
  account_id     = var.target_accounts[floor(count.index / length(var.target_regions))]
  region         = var.target_regions[count.index % length(var.target_regions)]

  operation_preferences {
    failure_tolerance_count = var.failure_tolerance_count
    max_concurrent_count    = var.max_concurrent_count
    region_concurrency_type = var.region_concurrency_type
  }
}

# For SERVICE_MANAGED (AWS Organizations), use deployment targets
resource "aws_cloudformation_stack_set_instance" "method_integration_org" {
  count = var.permission_model == "SERVICE_MANAGED" && (var.deploy_to_organization || (var.deploy_to_organizational_units && length(var.organizational_unit_ids) > 0)) ? 1 : 0

  stack_set_name = aws_cloudformation_stack_set.method_integration.name

  deployment_targets {
    organizational_unit_ids = var.organizational_unit_ids
  }

  # Deploy to all specified regions
  region = var.target_regions[0]

  operation_preferences {
    failure_tolerance_count = var.failure_tolerance_count
    max_concurrent_count    = var.max_concurrent_count
    region_concurrency_type = var.region_concurrency_type
  }
}
