# Method AWS Integration - StackSet Terraform Module

This Terraform module deploys the Method AWS integration CloudFormation StackSet to multiple AWS accounts in an organization.

## Overview

This module creates:

- A CloudFormation StackSet that can deploy to multiple accounts
- IAM roles with SecurityAudit permissions in each target account
- Lambda functions that register each AWS account with Method's platform
- Unique external IDs for secure cross-account access per account

## Prerequisites

- Terraform >= 1.0
- AWS Provider >= 4.0
- AWS Organizations set up (for SERVICE_MANAGED mode)
- CloudFormation StackSets enabled in your organization
- AWS credentials configured with permissions to create StackSets, IAM roles, and Lambda functions
- Method platform account with OAuth2 credentials

## Deployment Modes

### SERVICE_MANAGED (Recommended for AWS Organizations)

This mode integrates with AWS Organizations and can automatically deploy to:

- Specific Organizational Units (OUs) - requires `deploy_to_organizational_units = true`
- Entire organization - requires `deploy_to_organization = true`
- Automatically to new accounts added to the organization
- Multiple regions simultaneously

**Safety Feature:** You must explicitly enable either `deploy_to_organizational_units` or `deploy_to_organization` to prevent accidental deployments. The module includes validation to ensure:

- Only one deployment target type is enabled at a time
- When deploying to OUs, at least one OU ID must be specified

### SELF_MANAGED

This mode allows you to specify exact account IDs and regions for deployment. Useful when:

- You don't use AWS Organizations
- You need fine-grained control over which accounts receive the integration
- You're deploying to accounts in different organizations

## Usage

### Basic Example - AWS Organizations (SERVICE_MANAGED) - Specific OUs

```hcl
module "method_integration_stackset" {
  source = "./terraform/stackset"

  method_client_id     = var.method_client_id
  method_client_secret = var.method_client_secret
  method_domain        = "your.method.domain"

  permission_model               = "SERVICE_MANAGED"
  deploy_to_organizational_units = true
  organizational_unit_ids        = ["ou-xxxx-xxxxxxxx", "ou-yyyy-yyyyyyyy"]

  target_regions = ["us-east-1", "us-west-2"]
}
```

### Basic Example - AWS Organizations (SERVICE_MANAGED) - Entire Organization

```hcl
module "method_integration_stackset" {
  source = "./terraform/stackset"

  method_client_id     = var.method_client_id
  method_client_secret = var.method_client_secret
  method_domain        = "your.method.domain"

  permission_model       = "SERVICE_MANAGED"
  deploy_to_organization = true

  target_regions = ["us-east-1", "us-west-2"]
}
```

### Basic Example - Specific Accounts (SELF_MANAGED)

```hcl
module "method_integration_stackset" {
  source = "./terraform/stackset"

  method_client_id     = var.method_client_id
  method_client_secret = var.method_client_secret
  method_domain        = "your.method.domain"

  permission_model = "SELF_MANAGED"
  target_accounts  = ["123456789012", "234567890123", "345678901234"]
  target_regions   = ["us-east-1"]
}
```

### Complete Example with All Options

```hcl
module "method_integration_stackset" {
  source = "./terraform/stackset"

  stack_set_name         = "method-integration-production"
  method_client_id       = var.method_client_id
  method_client_secret   = var.method_client_secret
  method_domain          = "your.method.domain"
  provider_name          = ""  # Uses default per-account naming
  iam_role_name          = "MethodIntegrationRole"
  method_aws_account_id  = "340350203523"

  # Organization-wide deployment to specific OUs
  permission_model               = "SERVICE_MANAGED"
  deploy_to_organizational_units = true
  organizational_unit_ids        = ["ou-xxxx-xxxxxxxx", "ou-yyyy-yyyyyyyy"]

  # Automatic deployment settings
  auto_deployment_enabled          = true
  retain_stacks_on_account_removal = false

  # Deployment preferences
  target_regions               = ["us-east-1", "us-west-2", "eu-west-1"]
  failure_tolerance_count      = 1
  max_concurrent_count         = 5
  region_concurrency_type      = "PARALLEL"
  configure_operation_preferences = true

  tags = {
    Environment = "production"
    ManagedBy   = "terraform"
    Purpose     = "SecurityIntegration"
  }
}

output "stack_set_arn" {
  value = module.method_integration_stackset.stack_set_arn
}
```

### Multi-Region Deployment

```hcl
module "method_integration_stackset" {
  source = "./terraform/stackset"

  method_client_id     = var.method_client_id
  method_client_secret = var.method_client_secret
  method_domain        = var.method_domain

  permission_model = "SELF_MANAGED"
  target_accounts  = ["123456789012", "234567890123"]
  target_regions   = [
    "us-east-1",
    "us-west-2",
    "eu-west-1",
    "ap-southeast-1"
  ]

  # Deploy sequentially to minimize concurrent changes
  region_concurrency_type = "SEQUENTIAL"
  max_concurrent_count    = 2
}
```

## Input Variables

| Variable                           | Description                                                            | Type           | Default                         | Required |
| ---------------------------------- | ---------------------------------------------------------------------- | -------------- | ------------------------------- | -------- |
| `stack_set_name`                   | Name of the CloudFormation StackSet                                    | `string`       | `"method-integration-stackset"` | No       |
| `method_client_id`                 | OAuth2 Client ID for the Method platform                               | `string`       | -                               | Yes      |
| `method_client_secret`             | OAuth2 Client Secret for the Method platform                           | `string`       | -                               | Yes      |
| `method_domain`                    | Domain for the Method platform                                         | `string`       | -                               | Yes      |
| `provider_name`                    | Name for the provider in Method platform (empty = per-account default) | `string`       | `""`                            | No       |
| `iam_role_name`                    | Name of IAM role for Method AWS integration                            | `string`       | `"MethodIntegrationRole"`       | No       |
| `method_aws_account_id`            | Method's AWS Account ID                                                | `string`       | `"340350203523"`                | No       |
| `permission_model`                 | Permission model: SERVICE_MANAGED or SELF_MANAGED                      | `string`       | `"SERVICE_MANAGED"`             | No       |
| `target_accounts`                  | AWS account IDs to deploy to (SELF_MANAGED only)                       | `list(string)` | `[]`                            | No       |
| `target_regions`                   | AWS regions to deploy to                                               | `list(string)` | `["us-east-1"]`                 | No       |
| `organizational_unit_ids`          | OU IDs to deploy to (SERVICE_MANAGED only)                             | `list(string)` | `[]`                            | No       |
| `deploy_to_organizational_units`   | Enable deployment to specific OUs (SERVICE_MANAGED only)               | `bool`         | `false`                         | No       |
| `deploy_to_organization`           | Deploy to entire organization (SERVICE_MANAGED only)                   | `bool`         | `false`                         | No       |
| `auto_deployment_enabled`          | Auto-deploy to new accounts (SERVICE_MANAGED only)                     | `bool`         | `true`                          | No       |
| `retain_stacks_on_account_removal` | Retain stacks when accounts removed (SERVICE_MANAGED only)             | `bool`         | `false`                         | No       |
| `configure_operation_preferences`  | Configure operation preferences                                        | `bool`         | `true`                          | No       |
| `failure_tolerance_count`          | Accounts that can fail before stopping                                 | `number`       | `0`                             | No       |
| `max_concurrent_count`             | Maximum concurrent deployments                                         | `number`       | `1`                             | No       |
| `region_concurrency_type`          | Region concurrency: SEQUENTIAL or PARALLEL                             | `string`       | `"SEQUENTIAL"`                  | No       |
| `tags`                             | Tags to apply to the StackSet                                          | `map(string)`  | `{}`                            | No       |

## Outputs

| Output            | Description                                    |
| ----------------- | ---------------------------------------------- |
| `stack_set_id`    | ID of the CloudFormation StackSet              |
| `stack_set_arn`   | ARN of the CloudFormation StackSet             |
| `stack_set_name`  | Name of the CloudFormation StackSet            |
| `stack_instances` | List of stack instance IDs (SELF_MANAGED only) |

## Security Considerations

- The `method_client_id` and `method_client_secret` are marked as sensitive
- Each deployed account gets a unique external ID for secure cross-account access
- The IAM role created has read-only SecurityAudit permissions
- When using SERVICE_MANAGED mode, ensure AWS Organizations CloudFormation StackSets service is enabled

## Deployment Steps

### For SERVICE_MANAGED (AWS Organizations)

1. **Enable trusted access for CloudFormation StackSets in your organization:**

   ```bash
   aws organizations enable-aws-service-access \
     --service-principal member.org.stacksets.cloudformation.amazonaws.com
   ```

2. **Initialize Terraform:**

   ```bash
   terraform init
   ```

3. **Review the plan:**

   ```bash
   terraform plan
   ```

4. **Apply the configuration:**
   ```bash
   terraform apply
   ```

### For SELF_MANAGED

1. **Ensure you have the necessary IAM roles in target accounts:**

   - AWSCloudFormationStackSetExecutionRole in each target account
   - AWSCloudFormationStackSetAdministrationRole in the administrator account

2. **Initialize Terraform:**

   ```bash
   terraform init
   ```

3. **Review the plan:**

   ```bash
   terraform plan
   ```

4. **Apply the configuration:**
   ```bash
   terraform apply
   ```

## Monitoring Deployment

### View StackSet Status

```bash
aws cloudformation list-stack-sets
aws cloudformation describe-stack-set --stack-set-name method-integration-stackset
```

### View Stack Instances

```bash
aws cloudformation list-stack-instances --stack-set-name method-integration-stackset
```

### View Instance Details

```bash
aws cloudformation describe-stack-instance \
  --stack-set-name method-integration-stackset \
  --stack-instance-account 123456789012 \
  --stack-instance-region us-east-1
```

## Updating the StackSet

To update the integration across all accounts:

```bash
terraform apply
```

The StackSet will automatically update all stack instances according to your operation preferences.

## Removing the Integration

To remove the Method integration from all accounts:

```bash
terraform destroy
```

This will:

- Delete all stack instances
- Remove IAM roles from all accounts
- Delete Lambda functions
- Deregister providers from Method's platform
- Delete the StackSet

## Troubleshooting

### StackSet Creation Fails

Check:

1. AWS Organizations trusted access is enabled (SERVICE_MANAGED)
2. Required IAM roles exist in target accounts (SELF_MANAGED)
3. Method OAuth2 credentials are valid
4. You have permission to create StackSets in the management account

### Stack Instance Fails to Deploy

Check:

1. Target account/region is valid
2. IAM role name doesn't conflict
3. CloudWatch Logs for the Lambda function in the target account

### Deployment is Slow

Adjust operation preferences:

- Increase `max_concurrent_count`
- Change `region_concurrency_type` to "PARALLEL"
- Increase `failure_tolerance_count` if some failures are acceptable

### View Failed Operations

```bash
aws cloudformation list-stack-set-operations \
  --stack-set-name method-integration-stackset \
  --query "Summaries[?Status=='FAILED']"
```

## Best Practices

1. **Start small:** Test with a single OU or account before organization-wide deployment
2. **Use staging:** Deploy to a test OU first
3. **Monitor deployments:** Watch CloudFormation events during initial rollout
4. **Set appropriate concurrency:** Balance deployment speed with stability
5. **Enable auto-deployment:** For SERVICE_MANAGED mode, automatically deploy to new accounts
6. **Use tags:** Tag StackSets for cost tracking and organization

## Advanced Scenarios

### Gradual Rollout

```hcl
# Phase 1: Deploy to dev OU
deploy_to_organizational_units = true
organizational_unit_ids = ["ou-dev-xxxxxxxx"]
max_concurrent_count    = 2

# Phase 2: Add staging OU (update the list)
deploy_to_organizational_units = true
organizational_unit_ids = ["ou-dev-xxxxxxxx", "ou-staging-xxxxxxxx"]

# Phase 3: Add production OU
deploy_to_organizational_units = true
organizational_unit_ids = [
  "ou-dev-xxxxxxxx",
  "ou-staging-xxxxxxxx",
  "ou-prod-xxxxxxxx"
]
```

### Custom Failure Handling

```hcl
# Allow 20% failure rate before stopping
failure_tolerance_count = 10  # For 50 accounts
max_concurrent_count    = 10
region_concurrency_type = "PARALLEL"
```

### Adding SNS Notifications for StackSet Events

Monitor StackSet operations across your organization with SNS notifications using EventBridge:

```hcl
# main.tf

# Create SNS topic for StackSet notifications
resource "aws_sns_topic" "stackset_notifications" {
  name = "method-stackset-notifications"
}

resource "aws_sns_topic_subscription" "email" {
  topic_arn = aws_sns_topic.stackset_notifications.arn
  protocol  = "email"
  endpoint  = "cloud-ops@example.com"
}

# Deploy the StackSet
module "method_integration_stackset" {
  source = "../../terraform/stackset"

  method_client_id     = var.method_client_id
  method_client_secret = var.method_client_secret
  method_domain        = var.method_domain

  permission_model               = "SERVICE_MANAGED"
  deploy_to_organizational_units = true
  organizational_unit_ids        = var.organizational_unit_ids
  target_regions                 = var.target_regions
}

# EventBridge rule for StackSet status changes
resource "aws_cloudwatch_event_rule" "stackset_events" {
  name        = "method-stackset-status-changes"
  description = "Capture StackSet operation events for Method integration"

  event_pattern = jsonencode({
    source      = ["aws.cloudformation"]
    detail-type = ["CloudFormation StackSet Status Change"]
    detail = {
      stack-set-name = [module.method_integration_stackset.stack_set_name]
    }
  })
}

resource "aws_cloudwatch_event_target" "sns" {
  rule      = aws_cloudwatch_event_rule.stackset_events.name
  target_id = "SendToSNS"
  arn       = aws_sns_topic.stackset_notifications.arn
}

# Allow EventBridge to publish to SNS
resource "aws_sns_topic_policy" "stackset_notifications" {
  arn = aws_sns_topic.stackset_notifications.arn

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "events.amazonaws.com"
      }
      Action   = "SNS:Publish"
      Resource = aws_sns_topic.stackset_notifications.arn
    }]
  })
}
```

**What You'll Receive:**

Notifications for:

- StackSet operations starting/completing
- Stack instance creation/updates
- Operation failures
- Drift detection results

**Example Notification:**

```json
{
  "version": "0",
  "id": "abc123...",
  "detail-type": "CloudFormation StackSet Status Change",
  "source": "aws.cloudformation",
  "account": "123456789012",
  "region": "us-east-1",
  "detail": {
    "stack-set-name": "method-integration-stackset",
    "operation-id": "xyz789...",
    "status": "SUCCEEDED",
    "status-reason": "Operation completed successfully"
  }
}
```

### Monitoring StackSet Health

Monitor your StackSet deployment:

```bash
# Check StackSet status
aws cloudformation describe-stack-set \
  --stack-set-name method-integration-stackset

# List all instances
aws cloudformation list-stack-instances \
  --stack-set-name method-integration-stackset

# Find failed instances
aws cloudformation list-stack-instances \
  --stack-set-name method-integration-stackset \
  --query "Summaries[?Status=='OUTDATED' || Status=='FAILED']"

# Monitor operations
aws cloudformation list-stack-set-operations \
  --stack-set-name method-integration-stackset \
  --max-items 5
```

## Support

For issues related to:

- **Terraform module:** Check CloudFormation StackSet operations in AWS Console
- **Method platform:** Contact Method support
- **AWS Organizations:** Review AWS Organizations and StackSets documentation

## License

This module deploys Method's AWS integration. Refer to your agreement with Method for terms of use.
