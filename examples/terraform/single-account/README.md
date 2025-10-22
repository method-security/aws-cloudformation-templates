# Terraform Single Account Example

This example demonstrates deploying the Method AWS integration to a single account using Terraform.

## Prerequisites

- Terraform >= 1.0
- AWS credentials configured
- Method OAuth2 credentials

## Usage

### 1. Copy the example variables file

```bash
cp terraform.tfvars.example terraform.tfvars
```

### 2. Edit terraform.tfvars

Replace the placeholder values with your actual credentials:

```hcl
method_client_id     = "your-actual-client-id"
method_client_secret = "your-actual-client-secret"
method_domain        = "yourcompany.method.delivery"
```

**Important:** The `terraform.tfvars` file is already in `.gitignore` to prevent committing secrets.

### 3. Initialize Terraform

```bash
terraform init
```

### 4. Review the plan

```bash
terraform plan
```

This will show you what resources Terraform will create.

### 5. Deploy

```bash
terraform apply
```

Type `yes` when prompted to confirm.

### 6. View outputs

```bash
terraform output
```

To view the sensitive external ID:

```bash
terraform output -raw external_id
```

## What Gets Created

This configuration creates:
- CloudFormation stack named `method-integration`
- IAM role with SecurityAudit permissions
- Lambda function for Method platform registration
- Custom resource that generates unique external ID

## Customization

You can customize the deployment by editing `terraform.tfvars`:

```hcl
# Change the stack name
stack_name = "method-security-integration"

# Customize the provider name in Method dashboard
provider_name = "Production - AWS Account 123456789012"

# Use a different IAM role name
iam_role_name = "CustomMethodRole"

# Change the environment tag
environment = "staging"
```

## Updating the Integration

To update the deployment:

1. Edit `terraform.tfvars` with new values
2. Run `terraform plan` to preview changes
3. Run `terraform apply` to apply changes

## Destroying the Integration

To remove all resources:

```bash
terraform destroy
```

Type `yes` when prompted. This will:
- Deregister the provider from Method platform
- Delete the IAM role
- Delete the Lambda function
- Remove the CloudFormation stack

## Using Environment Variables

Instead of `terraform.tfvars`, you can use environment variables:

```bash
export TF_VAR_method_client_id="your-client-id"
export TF_VAR_method_client_secret="your-client-secret"
export TF_VAR_method_domain="yourcompany.method.delivery"

terraform apply
```

## Using AWS Secrets Manager

For better security, store credentials in AWS Secrets Manager:

```hcl
# Add to main.tf
data "aws_secretsmanager_secret_version" "method_creds" {
  secret_id = "method/oauth-credentials"
}

locals {
  method_creds = jsondecode(data.aws_secretsmanager_secret_version.method_creds.secret_string)
}

module "method_integration" {
  source = "../../../terraform/single-account"

  method_client_id     = local.method_creds.client_id
  method_client_secret = local.method_creds.client_secret
  method_domain        = local.method_creds.domain

  # ... other variables
}
```

## Remote State

For team collaboration, use remote state:

```hcl
# Add to main.tf
terraform {
  backend "s3" {
    bucket = "my-terraform-state"
    key    = "method-integration/terraform.tfstate"
    region = "us-east-1"
  }
}
```

## Troubleshooting

### Error: "No access token received"

Check your Method credentials:
```bash
# Verify credentials are set
terraform console
> var.method_client_id
> var.method_domain
```

### Error: "Role already exists"

An existing IAM role conflicts. Either:
1. Delete the existing role
2. Change `iam_role_name` in `terraform.tfvars`

### View CloudFormation Stack

```bash
aws cloudformation describe-stacks --stack-name method-integration
```

### View Lambda Logs

```bash
aws logs tail /aws/lambda/method-integration-MethodAPICallFunction-XXXXX --follow
```

## Advanced Usage

### Multiple Environments

Deploy to different environments using workspaces:

```bash
# Create workspaces
terraform workspace new dev
terraform workspace new staging
terraform workspace new prod

# Deploy to each
terraform workspace select dev
terraform apply -var="environment=dev" -var="stack_name=method-integration-dev"

terraform workspace select prod
terraform apply -var="environment=prod" -var="stack_name=method-integration-prod"
```

### Integration with Existing Infrastructure

```hcl
# main.tf
module "method_integration" {
  source = "../../../terraform/single-account"

  method_client_id     = var.method_client_id
  method_client_secret = var.method_client_secret
  method_domain        = var.method_domain

  tags = merge(
    var.common_tags,
    {
      Project = "Security"
    }
  )
}

# Reference outputs in other resources
resource "aws_ssm_parameter" "method_role_arn" {
  name  = "/method/role-arn"
  type  = "String"
  value = module.method_integration.method_integration_role_arn
}
```

## Expected Output

After successful deployment:

```
Outputs:

provider_id = "550e8400-e29b-41d4-a716-446655440000"
provider_name = "Production AWS Account"
role_arn = "arn:aws:iam::123456789012:role/MethodIntegrationRole"
role_name = "MethodIntegrationRole"

external_id = <sensitive>
```

## Next Steps

1. Log in to Method dashboard
2. Verify your account appears in Providers
3. Check Method can scan your account
4. Review security findings

## See Also

- [Terraform Module Documentation](../../../terraform/single-account/README.md)
- [CloudFormation Alternative](../../cloudformation/single-account/README.md)
- [StackSet Example](../stackset/README.md) - For multiple accounts
