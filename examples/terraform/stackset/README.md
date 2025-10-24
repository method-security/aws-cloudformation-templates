# Terraform StackSet Example

This example demonstrates deploying the Method AWS integration to multiple accounts using Terraform and CloudFormation StackSets.

## Prerequisites

- Terraform >= 1.0
- AWS credentials for **management account**
- AWS Organizations enabled
- CloudFormation StackSets trusted access enabled
- Method OAuth2 credentials

## Setup

### 1. Enable CloudFormation StackSets in your organization

```bash
aws organizations enable-aws-service-access \
  --service-principal member.org.stacksets.cloudformation.amazonaws.com
```

### 2. Copy the example variables file

```bash
cp terraform.tfvars.example terraform.tfvars
```

### 3. Edit terraform.tfvars

**For SERVICE_MANAGED (AWS Organizations) - Deploy to Specific OUs:**

```hcl
method_client_id     = "your-actual-client-id"
method_client_secret = "your-actual-client-secret"
method_domain        = "your.method.domain"

permission_model = "SERVICE_MANAGED"

# Enable OU deployment and specify OUs
deploy_to_organizational_units = true
organizational_unit_ids = [
  "ou-xxxx-xxxxxxxx",  # Replace with your actual OU IDs
  "ou-yyyy-yyyyyyyy",
]

target_regions = ["us-east-1", "us-west-2"]
```

**For SERVICE_MANAGED (AWS Organizations) - Deploy to Entire Organization:**

```hcl
method_client_id     = "your-actual-client-id"
method_client_secret = "your-actual-client-secret"
method_domain        = "your.method.domain"

permission_model = "SERVICE_MANAGED"

# Deploy to entire organization
deploy_to_organization = true

target_regions = ["us-east-1", "us-west-2"]
```

**For SELF_MANAGED (Specific Accounts):**

```hcl
method_client_id     = "your-actual-client-id"
method_client_secret = "your-actual-client-secret"
method_domain        = "your.method.domain"

permission_model = "SELF_MANAGED"

target_accounts = [
  "123456789012",
  "234567890123",
  "345678901234",
]

target_regions = ["us-east-1"]
```

## Usage

### 1. Initialize Terraform

```bash
terraform init
```

### 2. Review the plan

```bash
terraform plan
```

This shows you:

- The StackSet to be created
- Accounts/OUs that will receive stack instances
- Regions for deployment

### 3. Deploy

```bash
terraform apply
```

Type `yes` when prompted. This may take several minutes depending on the number of accounts.

### 4. Monitor deployment

```bash
# View StackSet status
terraform show

# Check AWS Console
# Navigate to CloudFormation → StackSets in AWS Console
```

## What Gets Created

This configuration creates:

- **CloudFormation StackSet** in the management account
- **Stack instances** in each target account/region
- **Per account**: IAM role, Lambda function, registration with Method

## Deployment Modes

### SERVICE_MANAGED (Recommended for AWS Organizations)

Deploys to organizational units with automatic deployment to new accounts:

**Deploy to Specific OUs:**

```hcl
permission_model               = "SERVICE_MANAGED"
deploy_to_organizational_units = true
organizational_unit_ids        = ["ou-xxxx-xxxxxxxx"]
auto_deployment_enabled        = true
```

**Deploy to Entire Organization:**

```hcl
permission_model           = "SERVICE_MANAGED"
deploy_to_organization     = true
auto_deployment_enabled    = true
```

**Benefits:**

- Automatic deployment to new accounts
- Centralized management
- Easier to maintain

**Note:** You must explicitly set either `deploy_to_organizational_units = true` (for specific OUs) or `deploy_to_organization = true` (for entire org). This prevents accidental deployments.

### SELF_MANAGED (For Specific Accounts)

Deploys to specific account IDs:

```hcl
permission_model = "SELF_MANAGED"
target_accounts  = ["123456789012", "234567890123"]
```

**Benefits:**

- Fine-grained control
- Works across organizations
- Explicit account targeting

## Phased Rollout Example

Deploy gradually to minimize risk:

**Phase 1: Dev OU**

```hcl
deploy_to_organizational_units = true
organizational_unit_ids = ["ou-dev-xxxxxxxx"]
max_concurrent_count    = 2
```

```bash
terraform apply
# Verify in Method dashboard
```

**Phase 2: Add Staging**

```hcl
deploy_to_organizational_units = true
organizational_unit_ids = [
  "ou-dev-xxxxxxxx",
  "ou-staging-xxxxxxxx"
]
max_concurrent_count = 5
```

```bash
terraform apply
```

**Phase 3: Add Production**

```hcl
deploy_to_organizational_units = true
organizational_unit_ids = [
  "ou-dev-xxxxxxxx",
  "ou-staging-xxxxxxxx",
  "ou-prod-xxxxxxxx"
]
max_concurrent_count    = 10
failure_tolerance_count = 2
```

```bash
terraform apply
```

## Multi-Region Deployment

Deploy to multiple regions simultaneously:

```hcl
target_regions = [
  "us-east-1",
  "us-west-2",
  "eu-west-1",
  "ap-southeast-1"
]

# Deploy regions in parallel for speed
region_concurrency_type = "PARALLEL"
max_concurrent_count    = 10
```

## Operation Preferences

Control how deployments proceed:

### Conservative (Safer)

```hcl
failure_tolerance_count = 0
max_concurrent_count    = 1
region_concurrency_type = "SEQUENTIAL"
```

- Stops on first failure
- One account at a time
- Regions deployed sequentially

### Balanced (Recommended)

```hcl
failure_tolerance_count = 1
max_concurrent_count    = 5
region_concurrency_type = "SEQUENTIAL"
```

- Allows 1 failure
- 5 accounts concurrently
- Regions deployed sequentially

### Aggressive (Faster)

```hcl
failure_tolerance_count = 5
max_concurrent_count    = 20
region_concurrency_type = "PARALLEL"
```

- Allows 5 failures
- 20 accounts concurrently
- All regions in parallel

## Updating the StackSet

To update all accounts (e.g., change settings):

1. Edit `terraform.tfvars`
2. Run `terraform plan` to preview changes
3. Run `terraform apply` to update all instances

Terraform will automatically update the StackSet and all instances.

## Adding New Accounts/OUs

### Add More OUs

Edit `terraform.tfvars`:

```hcl
deploy_to_organizational_units = true
organizational_unit_ids = [
  "ou-xxxx-xxxxxxxx",  # Existing
  "ou-zzzz-zzzzzzzz",  # New OU
]
```

Run:

```bash
terraform apply
```

### Add More Accounts (SELF_MANAGED)

Edit `terraform.tfvars`:

```hcl
target_accounts = [
  "123456789012",  # Existing
  "234567890123",  # Existing
  "456789012345",  # New account
]
```

Run:

```bash
terraform apply
```

## Removing the Integration

To remove from all accounts:

```bash
terraform destroy
```

Type `yes` when prompted. This will:

1. Delete all stack instances
2. Deregister all providers from Method
3. Delete all IAM roles
4. Delete the StackSet

**Note:** This may take 10-30 minutes depending on the number of accounts.

## Monitoring

### View StackSet in AWS Console

1. Navigate to CloudFormation → StackSets
2. Select `method-integration-stackset`
3. View:
   - Stack instances (accounts/regions)
   - Operations history
   - Failed instances

### Check Terraform State

```bash
# List all resources
terraform state list

# Show StackSet details
terraform state show module.method_integration_stackset.aws_cloudformation_stack_set.method_integration
```

### View Deployment Status

```bash
# Using AWS CLI
aws cloudformation list-stack-instances \
  --stack-set-name method-integration-stackset

# Check for failed instances
aws cloudformation list-stack-instances \
  --stack-set-name method-integration-stackset \
  --query "Summaries[?Status=='FAILED']"
```

## Troubleshooting

### Error: "Service-managed permission model requires Organizations access"

**Solution:**

- Ensure you've enabled trusted access (see Setup step 1)
- Verify you're using management account credentials

### Some Instances Fail

**Diagnosis:**

```bash
# Find failed instances
aws cloudformation list-stack-instances \
  --stack-set-name method-integration-stackset \
  --query "Summaries[?Status=='OUTDATED' || Status=='FAILED']"

# Check specific instance
aws cloudformation describe-stack-instance \
  --stack-set-name method-integration-stackset \
  --stack-instance-account 123456789012 \
  --stack-instance-region us-east-1
```

**Common causes:**

- IAM role name conflicts in specific accounts
- Account quotas/limits
- Network connectivity issues
- Invalid Method credentials

### Deployment is Slow

**Solutions:**

1. Increase `max_concurrent_count`:

   ```hcl
   max_concurrent_count = 20
   ```

2. Use parallel region deployment:

   ```hcl
   region_concurrency_type = "PARALLEL"
   ```

3. Increase failure tolerance:
   ```hcl
   failure_tolerance_count = 5
   ```

### "External ID mismatch" in Method Dashboard

**Solution:**
Each account gets a unique external ID. Check CloudFormation outputs in each account:

```bash
aws cloudformation describe-stacks \
  --stack-name StackSet-method-integration-stackset-XXXXX \
  --query 'Stacks[0].Outputs'
```

## Advanced Usage

### Using Terraform Workspaces

Manage multiple deployments:

```bash
# Create workspaces
terraform workspace new dev
terraform workspace new prod

# Deploy to dev
terraform workspace select dev
terraform apply -var="environment=dev" -var="stack_set_name=method-dev-stackset"

# Deploy to prod
terraform workspace select prod
terraform apply -var="environment=prod" -var="stack_set_name=method-prod-stackset"
```

### Remote State for Team Collaboration

```hcl
# Add to main.tf
terraform {
  backend "s3" {
    bucket         = "my-terraform-state"
    key            = "method-stackset/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "terraform-state-lock"
  }
}
```

### Integration with Existing Infrastructure

```hcl
# Reference other resources
data "aws_organizations_organization" "current" {}

locals {
  all_ou_ids = [for ou in data.aws_organizations_organization.current.roots : ou.id]
}

module "method_integration_stackset" {
  source = "../../../terraform/stackset"

  # Use dynamic OU list
  organizational_unit_ids = local.all_ou_ids

  # ... other configuration
}
```

### Selective Deployment by Tags

Use Terraform's `count` or `for_each` to conditionally deploy:

```hcl
locals {
  deploy_to_prod = var.environment == "production"
}

module "method_integration_stackset" {
  count = local.deploy_to_prod ? 1 : 0

  source = "../../../terraform/stackset"
  # ... configuration
}
```

## Best Practices

1. **Test First**: Deploy to dev/test OUs before production
2. **Phased Rollout**: Gradually add OUs/accounts
3. **Monitor Operations**: Watch for failures during initial rollout
4. **Use Auto-Deployment**: For SERVICE_MANAGED mode
5. **Set Reasonable Concurrency**: Balance speed with stability
6. **Tag Resources**: Use consistent tagging for organization
7. **Document Deployments**: Keep track of which OUs/accounts are deployed
8. **Remote State**: Use S3 backend for team collaboration
9. **Version Control**: Commit configuration (not credentials)
10. **Regular Updates**: Keep Terraform and providers updated

## Expected Timeline

Deployment times vary by number of accounts:

- **10 accounts**: 10-15 minutes
- **50 accounts**: 20-30 minutes (with `max_concurrent_count=10`)
- **100 accounts**: 30-60 minutes (with `max_concurrent_count=20`)

## Cost Considerations

Method integration creates:

- IAM roles: No cost
- Lambda functions: Minimal cost (only runs during stack operations)
- CloudFormation: No additional cost

**Estimated cost:** < $1/month for typical usage

## Next Steps

After successful deployment:

1. Log in to Method dashboard
2. Verify all accounts appear in Providers list
3. Check that Method can scan all accounts
4. Review security findings across your organization
5. Set up alerts for new findings
6. Configure compliance reporting

## See Also

- [Terraform StackSet Module Documentation](../../../terraform/stackset/README.md)
- [CloudFormation StackSet Alternative](../../cloudformation/stackset/README.md)
- [Single Account Example](../single-account/README.md) - For individual accounts
- [AWS StackSets Documentation](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/what-is-cfnstacksets.html)
