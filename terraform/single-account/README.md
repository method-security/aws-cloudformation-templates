# Method AWS Integration - Single Account Terraform Module

This Terraform module deploys the Method AWS integration CloudFormation stack to a single AWS account.

## Overview

This module creates:

- An IAM role with SecurityAudit permissions for Method platform access
- A Lambda function that registers the AWS account with Method's platform
- A custom CloudFormation resource that generates a unique external ID for secure cross-account access

## Prerequisites

- Terraform >= 1.0
- AWS Provider >= 4.0
- AWS credentials configured with permissions to create CloudFormation stacks, IAM roles, and Lambda functions
- Method platform account with OAuth2 credentials

## Usage

### Basic Example

```hcl
module "method_integration" {
  source = "./terraform/single-account"

  method_client_id     = var.method_client_id
  method_client_secret = var.method_client_secret
  method_domain        = "your.method.domain"
}
```

### Complete Example

```hcl
module "method_integration" {
  source = "./terraform/single-account"

  stack_name             = "method-integration"
  method_client_id       = var.method_client_id
  method_client_secret   = var.method_client_secret
  method_domain          = "your.method.domain"
  provider_name          = "Production AWS Account"
  iam_role_name          = "MethodIntegrationRole"
  method_aws_account_id  = "340350203523"

  tags = {
    Environment = "production"
    ManagedBy   = "terraform"
  }
}

output "role_arn" {
  value = module.method_integration.method_integration_role_arn
}

output "provider_id" {
  value = module.method_integration.provider_id
}
```

### Using with Terraform Cloud or Enterprise

```hcl
module "method_integration" {
  source = "./terraform/single-account"

  method_client_id     = var.method_client_id
  method_client_secret = var.method_client_secret
  method_domain        = var.method_domain
}

# Store sensitive outputs in Terraform state only
output "external_id" {
  value     = module.method_integration.external_id
  sensitive = true
}
```

## Input Variables

| Variable                | Description                                        | Type          | Default                    | Required |
| ----------------------- | -------------------------------------------------- | ------------- | -------------------------- | -------- |
| `stack_name`            | Name of the CloudFormation stack                   | `string`      | `"method-integration"`     | No       |
| `method_client_id`      | OAuth2 Client ID for the Method platform           | `string`      | -                          | Yes      |
| `method_client_secret`  | OAuth2 Client Secret for the Method platform       | `string`      | -                          | Yes      |
| `method_domain`         | Domain for the Method platform                     | `string`      | -                          | Yes      |
| `provider_name`         | Name for the provider in Method platform           | `string`      | `"Method AWS Integration"` | No       |
| `iam_role_name`         | Name of IAM role for Method AWS integration        | `string`      | `"MethodIntegrationRole"`  | No       |
| `method_aws_account_id` | Method's AWS Account ID that will assume this role | `string`      | `"340350203523"`           | No       |
| `tags`                  | Tags to apply to the CloudFormation stack          | `map(string)` | `{}`                       | No       |

## Outputs

| Output                        | Description                                               | Sensitive |
| ----------------------------- | --------------------------------------------------------- | --------- |
| `method_integration_role_arn` | ARN of the Method Integration Role                        | No        |
| `external_id`                 | External ID for cross-account access from Method platform | Yes       |
| `provider_id`                 | Provider ID assigned by Method platform                   | No        |
| `provider_name`               | Provider name registered with Method platform             | No        |
| `role_name`                   | Name of the Method Integration Role                       | No        |
| `stack_id`                    | ID of the CloudFormation stack                            | No        |

## Security Considerations

- The `method_client_id` and `method_client_secret` are marked as sensitive and should be stored securely (e.g., AWS Secrets Manager, HashiCorp Vault, Terraform Cloud variables)
- The `external_id` output is marked as sensitive and should not be logged or exposed
- The IAM role created has read-only SecurityAudit permissions
- Cross-account access requires both the external ID and originates from Method's AWS account

## Deployment Steps

1. **Initialize Terraform:**

   ```bash
   terraform init
   ```

2. **Review the plan:**

   ```bash
   terraform plan
   ```

3. **Apply the configuration:**

   ```bash
   terraform apply
   ```

4. **Retrieve outputs:**
   ```bash
   terraform output
   terraform output -raw external_id  # For sensitive outputs
   ```

## Updating the Integration

To update the integration (e.g., change provider name or role name), modify the variables and run:

```bash
terraform apply
```

The CloudFormation stack will be updated in place.

## Removing the Integration

To remove the Method integration:

```bash
terraform destroy
```

This will:

- Delete the IAM role
- Remove the Lambda function
- Deregister the provider from Method's platform
- Delete the CloudFormation stack

## Advanced Configuration

### Adding SNS Notifications for Stack Events

By default, CloudFormation stack events are available in the AWS Console and CloudTrail. If you want real-time SNS notifications, you can add them to the underlying CloudFormation stack:

```hcl
# main.tf

# Create an SNS topic for notifications
resource "aws_sns_topic" "cloudformation_notifications" {
  name = "cloudformation-method-integration-notifications"
}

resource "aws_sns_topic_subscription" "email" {
  topic_arn = aws_sns_topic.cloudformation_notifications.arn
  protocol  = "email"
  endpoint  = "your-team@example.com"
}

# Use the Method module
module "method_integration" {
  source = "../../terraform/single-account"

  method_client_id     = var.method_client_id
  method_client_secret = var.method_client_secret
  method_domain        = var.method_domain

  tags = {
    Environment = "production"
  }
}

# Note: CloudFormation stacks created by Terraform don't directly support
# notification_arns parameter. For SNS notifications, consider:
# 1. Monitoring CloudTrail for CloudFormation API events
# 2. Creating EventBridge rules for CloudFormation events
# 3. Using CloudWatch alarms on CloudFormation metrics

# Example: EventBridge rule for CloudFormation events
resource "aws_cloudwatch_event_rule" "cfn_events" {
  name        = "method-integration-cloudformation-events"
  description = "Capture CloudFormation stack events for Method integration"

  event_pattern = jsonencode({
    source      = ["aws.cloudformation"]
    detail-type = ["CloudFormation Stack Status Change"]
    detail = {
      stack-id = [module.method_integration.stack_id]
    }
  })
}

resource "aws_cloudwatch_event_target" "sns" {
  rule      = aws_cloudwatch_event_rule.cfn_events.name
  target_id = "SendToSNS"
  arn       = aws_sns_topic.cloudformation_notifications.arn
}

resource "aws_sns_topic_policy" "cloudformation_notifications" {
  arn = aws_sns_topic.cloudformation_notifications.arn

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "events.amazonaws.com"
      }
      Action   = "SNS:Publish"
      Resource = aws_sns_topic.cloudformation_notifications.arn
    }]
  })
}
```

**What You'll Receive:**

EventBridge will send notifications to SNS for:

- Stack creation started/completed
- Stack updates
- Stack deletion
- Resource failures

### Monitoring Stack Health

Monitor the CloudFormation stack created by this module:

```bash
# Get stack status
aws cloudformation describe-stacks \
  --stack-name method-integration \
  --query 'Stacks[0].StackStatus'

# Watch for stack events
aws cloudformation describe-stack-events \
  --stack-name method-integration \
  --max-items 10
```

## Troubleshooting

### Stack Creation Fails

If the stack creation fails, check:

1. AWS credentials have sufficient permissions
2. Method OAuth2 credentials are valid
3. Method domain is correct
4. IAM role name doesn't conflict with existing roles

### View CloudFormation Stack Events

```bash
aws cloudformation describe-stack-events --stack-name method-integration
```

### Access Terraform State

```bash
terraform show
terraform state list
```

## Support

For issues related to:

- **Terraform module:** Check the CloudFormation stack events in AWS Console
- **Method platform:** Contact Method support with your Provider ID
- **Integration errors:** Review Lambda function logs in CloudWatch

## License

This module deploys Method's AWS integration. Refer to your agreement with Method for terms of use.
