# Method AWS Integration - Terraform Modules

This directory contains Terraform modules for deploying Method's AWS security integration using CloudFormation templates.

## Available Modules

### 1. Single Account Module (`single-account/`)

Deploy the Method integration to a **single AWS account**.

**Use this when:**

- You want to integrate one AWS account with Method
- You're testing the integration
- You don't use AWS Organizations
- You need a simple, straightforward deployment

[→ View Single Account Module Documentation](./single-account/README.md)

### 2. StackSet Module (`stackset/`)

Deploy the Method integration to **multiple AWS accounts** using CloudFormation StackSets.

**Use this when:**

- You use AWS Organizations and want to deploy to multiple accounts
- You need to integrate dozens or hundreds of AWS accounts
- You want automatic deployment to new accounts
- You need centralized management of the integration

[→ View StackSet Module Documentation](./stackset/README.md)

## Quick Start

### Option 1: Single Account Deployment

```hcl
# main.tf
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
  region = "us-east-1"
}

module "method_integration" {
  source = "./terraform/single-account"

  method_client_id     = var.method_client_id
  method_client_secret = var.method_client_secret
  method_domain        = "your.method.domain"
}

output "role_arn" {
  value = module.method_integration.method_integration_role_arn
}
```

Deploy:

```bash
terraform init
terraform plan
terraform apply
```

### Option 2: Organization-Wide Deployment

```hcl
# main.tf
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
  region = "us-east-1"
}

module "method_integration_stackset" {
  source = "./terraform/stackset"

  method_client_id     = var.method_client_id
  method_client_secret = var.method_client_secret
  method_domain        = "your.method.domain"

  permission_model        = "SERVICE_MANAGED"
  organizational_unit_ids = ["ou-xxxx-xxxxxxxx"]  # Your OU IDs
  deploy_to_organization  = true

  target_regions = ["us-east-1", "us-west-2"]
}

output "stack_set_arn" {
  value = module.method_integration_stackset.stack_set_arn
}
```

Deploy:

```bash
# Enable CloudFormation StackSets in your organization
aws organizations enable-aws-service-access \
  --service-principal member.org.stacksets.cloudformation.amazonaws.com

terraform init
terraform plan
terraform apply
```

## Architecture

Both modules deploy CloudFormation templates that create:

1. **IAM Role**: Cross-account role with SecurityAudit permissions
2. **Lambda Function**: Registers the account with Method's platform
3. **Custom Resource**: Generates unique external ID for secure access

### Single Account Architecture

```
┌─────────────────────────────────────┐
│         Your AWS Account            │
│                                     │
│  ┌─────────────────────────────┐    │
│  │  CloudFormation Stack       │    │
│  │                             │    │
│  │  • IAM Role                 │    │
│  │  • Lambda Function          │    │
│  │  • Custom Resource          │    │
│  └─────────────────────────────┘    │
│                 ↓                   │
│             Registers               │
└─────────────────────────────────────┘
                  ↓
        ┌─────────────────────┐
        │  Method Platform    │
        │  (External ID)      │
        └─────────────────────┘
```

### StackSet Architecture

```
┌───────────────────────────────────────────────┐
│      Management Account                       │
│                                               │
│  ┌─────────────────────────────────────────┐  │
│  │  CloudFormation StackSet                │  │
│  └─────────────────────────────────────────┘  │
│                                               │
└───────────────────────────────────────────────┘
              ↓ Deploys to
    ┌─────────────────┬───────────────┐
    ↓                 ↓               ↓
┌─────────┐      ┌─────────┐    ┌─────────┐
│Account 1│      │Account 2│    │Account 3│
│  Stack  │      │  Stack  │    │  Stack  │
└─────────┘      └─────────┘    └─────────┘
    ↓                 ↓               ↓
    └─────────────────┴───────────────┘
                      ↓
           ┌─────────────────────┐
           │  Method Platform    │
           │  (Multiple Accounts)│
           └─────────────────────┘
```

## Comparison: Single Account vs StackSet

| Feature               | Single Account         | StackSet                       |
| --------------------- | ---------------------- | ------------------------------ |
| **Accounts**          | One                    | Many (10s to 1000s)            |
| **Management**        | Per-account            | Centralized                    |
| **Use Case**          | Simple, single account | Enterprise, multi-account      |
| **AWS Organizations** | Not required           | Recommended                    |
| **Auto-deployment**   | N/A                    | Yes (new accounts)             |
| **Deployment Time**   | Fast (minutes)         | Slower (depends on # accounts) |
| **Complexity**        | Low                    | Medium                         |

## Prerequisites

### Both Modules

- Terraform >= 1.0
- AWS credentials with appropriate permissions
- Method platform account with OAuth2 credentials
  - Client ID
  - Client Secret
  - Domain

### Single Account Module

- Permissions to create:
  - CloudFormation stacks
  - IAM roles
  - Lambda functions

### StackSet Module

**SERVICE_MANAGED mode (recommended):**

- AWS Organizations enabled
- CloudFormation StackSets trusted access enabled
- Permissions to create StackSets in management account

**SELF_MANAGED mode:**

- AWSCloudFormationStackSetAdministrationRole in administrator account
- AWSCloudFormationStackSetExecutionRole in each target account

## Configuration Variables

### Obtaining Method Credentials

1. Log in to your Method platform account
2. Navigate to Settings → API Credentials
3. Create new OAuth2 client credentials
4. Note your Client ID, Client Secret, and Domain

### Storing Credentials Securely

**Option 1: Terraform Variables File**

```hcl
# terraform.tfvars (add to .gitignore!)
method_client_id     = "your-client-id"
method_client_secret = "your-client-secret"
method_domain        = "your.method.domain"
```

**Option 2: Environment Variables**

```bash
export TF_VAR_method_client_id="your-client-id"
export TF_VAR_method_client_secret="your-client-secret"
export TF_VAR_method_domain="your.method.domain"
```

**Option 3: Terraform Cloud/Enterprise**
Configure sensitive variables in your workspace settings.

**Option 4: AWS Secrets Manager**

```hcl
data "aws_secretsmanager_secret_version" "method_creds" {
  secret_id = "method/oauth-credentials"
}

locals {
  method_creds = jsondecode(data.aws_secretsmanager_secret_version.method_creds.secret_string)
}

module "method_integration" {
  source = "./terraform/single-account"

  method_client_id     = local.method_creds.client_id
  method_client_secret = local.method_creds.client_secret
  method_domain        = local.method_creds.domain
}
```

## Common Usage Patterns

### Pattern 1: Multiple Environments (Single Account Each)

```hcl
# Development account
module "method_dev" {
  source = "./terraform/single-account"

  stack_name           = "method-integration-dev"
  method_client_id     = var.method_client_id
  method_client_secret = var.method_client_secret
  method_domain        = var.method_domain
  provider_name        = "Development Account"

  tags = {
    Environment = "development"
  }
}

# Production account (deploy separately)
module "method_prod" {
  source = "./terraform/single-account"

  stack_name           = "method-integration-prod"
  method_client_id     = var.method_client_id
  method_client_secret = var.method_client_secret
  method_domain        = var.method_domain
  provider_name        = "Production Account"

  tags = {
    Environment = "production"
  }
}
```

### Pattern 2: Phased Organization Rollout

```hcl
# Phase 1: Dev/Test OUs only
module "method_integration_phase1" {
  source = "./terraform/stackset"

  stack_set_name       = "method-integration-phase1"
  method_client_id     = var.method_client_id
  method_client_secret = var.method_client_secret
  method_domain        = var.method_domain

  permission_model        = "SERVICE_MANAGED"
  organizational_unit_ids = ["ou-dev-xxx", "ou-test-xxx"]
  target_regions          = ["us-east-1"]

  max_concurrent_count = 5
}

# Phase 2: Add production OUs (update the list later)
# organizational_unit_ids = ["ou-dev-xxx", "ou-test-xxx", "ou-prod-xxx"]
```

### Pattern 3: Multi-Region with Self-Managed

```hcl
module "method_integration_accounts" {
  source = "./terraform/stackset"

  method_client_id     = var.method_client_id
  method_client_secret = var.method_client_secret
  method_domain        = var.method_domain

  permission_model = "SELF_MANAGED"
  target_accounts  = [
    "123456789012",  # Account 1
    "234567890123",  # Account 2
    "345678901234",  # Account 3
  ]

  target_regions = [
    "us-east-1",
    "us-west-2",
    "eu-west-1"
  ]

  # Deploy to all regions before moving to next account
  region_concurrency_type = "PARALLEL"
  max_concurrent_count    = 3
}
```

## Troubleshooting

### Common Issues

**Issue: "Access Denied" when creating StackSet**

- Ensure you're running Terraform in the management account
- Verify CloudFormation StackSets trusted access is enabled

**Issue: "Role name already exists"**

- The `iam_role_name` conflicts with an existing role
- Either delete the existing role or change `iam_role_name` variable

**Issue: "OAuth2 authentication failed"**

- Verify Client ID and Client Secret are correct
- Ensure Method Domain is correct (e.g., "your.method.domain", not "https://your.method.domain")

**Issue: StackSet instances failing**

- Check CloudFormation events in target accounts
- Verify Lambda execution role has correct permissions
- Review CloudWatch Logs for the Lambda function

### Getting Help

1. **Check CloudFormation Console**: View stack events for detailed error messages
2. **Review Lambda Logs**: Check CloudWatch Logs for the Method API handler function
3. **Terraform State**: Use `terraform show` to inspect current state
4. **AWS Support**: For StackSets or Organizations issues
5. **Method Support**: For integration or platform issues

## Migrating Between Modules

### From Single Account to StackSet

If you deployed to multiple accounts individually and want to consolidate:

1. **Document existing deployments** (role ARNs, external IDs)
2. **Create StackSet** without deleting existing stacks
3. **Import existing stacks** into StackSet (AWS CLI)
4. **Remove individual Terraform configurations**

### From StackSet to Single Account

Generally not recommended, but if needed:

1. **Remove accounts from StackSet**
2. **Deploy single-account module** to those accounts
3. **Delete StackSet instance** for those accounts

## Best Practices

1. **Version Control**: Store Terraform configurations in version control
2. **State Management**: Use remote state (S3, Terraform Cloud) for team collaboration
3. **Sensitive Data**: Never commit credentials; use secure variable storage
4. **Testing**: Test in a non-production account first
5. **Documentation**: Document which accounts/OUs have the integration
6. **Monitoring**: Set up CloudWatch alarms for Lambda function errors
7. **Tagging**: Use consistent tags for cost tracking and organization

## Maintenance

### Updating the Integration

```bash
# Review changes
terraform plan

# Apply updates
terraform apply
```

### Viewing Current State

```bash
# List all resources
terraform state list

# Show specific resource details
terraform state show module.method_integration.aws_cloudformation_stack.method_integration
```

### Removing the Integration

```bash
# Plan destruction
terraform plan -destroy

# Remove integration
terraform destroy
```

## Security Considerations

- CloudFormation templates use least-privilege IAM roles
- External IDs provide additional security for cross-account access
- Lambda functions have minimal permissions (BasicExecutionRole)
- OAuth2 credentials are marked as sensitive in Terraform
- SecurityAudit policy provides read-only access to AWS resources

## Additional Resources

- [Method Platform Documentation](https://docs.method.delivery)
- [AWS CloudFormation StackSets Documentation](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/what-is-cfnstacksets.html)
- [Terraform AWS Provider Documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [AWS Organizations Documentation](https://docs.aws.amazon.com/organizations/)

## Support

For technical assistance:

- **Terraform module issues**: Review CloudFormation stack events and logs
- **Method platform issues**: Contact Method support
- **AWS infrastructure issues**: Consult AWS documentation or support

## License

These Terraform modules deploy Method's AWS integration CloudFormation templates. Refer to your agreement with Method for terms of use.
