# Method AWS CloudFormation Templates

CloudFormation templates for seamlessly integrating AWS accounts with Method's cybersecurity platform for comprehensive security posture evaluation.

## Overview

This repository contains production-ready CloudFormation templates that enable Method to perform read-only security assessments of your AWS infrastructure. Following proven enterprise patterns (similar to Datadog's approach), these templates create secure cross-account access with minimal permissions and maximum security.

## Template Architecture

```
📁 aws-cloudformation-templates/
├── 🔧 method-integration.yaml         # Single account deployment
├── 🌐 method-stackset-template.yaml   # Organization-wide deployment
├── 🔗 method-lambda-handler.yaml      # Shared Lambda component
├── 🔑 method-iam-role.yaml            # Shared IAM role component
├── 📖 DEPLOYMENT_GUIDE.md             # Detailed deployment instructions
└── 📋 README.md                       # This file
```

### Modular Design Benefits

- **Reusable Components**: Lambda and IAM role shared across deployments
- **DRY Principle**: Write once, deploy everywhere
- **Easy Maintenance**: Update shared components independently
- **Enterprise Ready**: Supports both single accounts and organization-wide rollouts

## Quick Start

### Single Account Setup

Deploy Method integration to a single AWS account:

```bash
aws cloudformation create-stack \
    --stack-name method-integration \
    --template-body file://method-integration.yaml \
    --parameters ParameterKey=MethodApiKey,ParameterValue=YOUR_API_KEY \
    --capabilities CAPABILITY_NAMED_IAM
```

### Organization-Wide Setup

Deploy across your entire AWS Organization using StackSets:

```bash
# 1. Upload templates to S3
aws s3 cp method-lambda-handler.yaml s3://your-bucket/
aws s3 cp method-iam-role.yaml s3://your-bucket/

# 2. Create StackSet
aws cloudformation create-stack-set \
    --stack-set-name method-integration-org \
    --template-url https://your-bucket.s3.amazonaws.com/method-stackset-template.yaml \
    --capabilities CAPABILITY_NAMED_IAM

# 3. Deploy to accounts
aws cloudformation create-stack-instances \
    --stack-set-name method-integration-org \
    --deployment-targets OrganizationalUnitIds=r-xxxx \
    --regions us-east-1
```

## What Gets Created

Each deployment creates:

| Resource                    | Purpose                                  | Permissions                             |
| --------------------------- | ---------------------------------------- | --------------------------------------- |
| **Method Integration Role** | Cross-account access for Method platform | AWS managed `SecurityAudit` (read-only) |
| **Lambda Function**         | Generates secure external IDs            | Basic Lambda execution only             |
| **Lambda Execution Role**   | Allows Lambda to run and log             | CloudWatch Logs write access            |

## Security Features

🔒 **External ID Protection**: Each account gets a unique 64-character cryptographic external ID
👁️ **Read-Only Access**: Only AWS managed `SecurityAudit` policy attached
🏗️ **Cross-Account Boundaries**: Strict isolation between your account and Method's
📝 **Full Audit Trail**: All access logged in CloudTrail
🔄 **Lifecycle Management**: Clean setup and teardown via CloudFormation

## Integration with Method

After deployment, the stack outputs the credentials Method needs:

```bash
# Get required values for Method onboarding
aws cloudformation describe-stacks \
    --stack-name method-integration \
    --query 'Stacks[0].Outputs[?OutputKey==`MethodIntegrationRoleArn`].OutputValue' \
    --output text

aws cloudformation describe-stacks \
    --stack-name method-integration \
    --query 'Stacks[0].Outputs[?OutputKey==`ExternalId`].OutputValue' \
    --output text
```

Provide Method with:

1. **Role ARN** - For assuming the role
2. **External ID** - For secure authentication
3. **Account ID** - For account identification

## Templates

### Core Templates

- **`method-integration.yaml`** - Main template for single account deployment
- **`method-stackset-template.yaml`** - StackSet template for organization deployment

### Shared Components

- **`method-lambda-handler.yaml`** - Reusable Lambda function for external ID generation
- **`method-iam-role.yaml`** - Reusable IAM role with SecurityAudit permissions

## Configuration Options

### Custom Role Name

```yaml
Parameters:
  IAMRoleName: "MyCustomMethodRole"
```

### Advanced Deployment

For advanced configurations, see [DEPLOYMENT_GUIDE.md](./DEPLOYMENT_GUIDE.md) for:

- StackSet deployment strategies
- Troubleshooting common issues
- Template customization options
- Best practices and recommendations

## Prerequisites

- AWS CLI configured with appropriate permissions
- For StackSets: AWS Organizations setup with trusted access enabled
- For nested stacks: Templates uploaded to accessible S3 locations

### Required IAM Permissions

The deployment user/role needs:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "cloudformation:*",
        "iam:CreateRole",
        "iam:AttachRolePolicy",
        "iam:PassRole",
        "lambda:CreateFunction",
        "lambda:GetFunction",
        "s3:GetObject"
      ],
      "Resource": "*"
    }
  ]
}
```

## Support & Troubleshooting

### Common Issues

- **Template not found**: Ensure S3 URLs are accessible
- **IAM permissions**: Verify deployment user has required permissions
- **StackSet failures**: Check AWS Organizations trusted access configuration

### Getting Help

1. Check CloudFormation stack events for detailed error messages
2. Review [DEPLOYMENT_GUIDE.md](./DEPLOYMENT_GUIDE.md) for comprehensive troubleshooting
3. Contact Method support with stack outputs for integration assistance

### Verification

```bash
# Verify role was created successfully
aws iam get-role --role-name MethodIntegrationRole

# Test from Method's perspective (requires Method account access)
aws sts assume-role \
    --role-arn arn:aws:iam::YOUR_ACCOUNT:role/MethodIntegrationRole \
    --role-session-name method-test \
    --external-id YOUR_EXTERNAL_ID
```

## Contributing

This repository contains the official Method AWS integration templates. For issues or feature requests:

1. Check existing issues and documentation
2. Test changes in a non-production environment first
3. Follow AWS CloudFormation best practices
4. Ensure security implications are considered

## License

These templates are provided by Method for customer use in integrating with the Method security platform.

---

**Ready to secure your AWS infrastructure?** Deploy these templates and connect with Method to start your comprehensive security evaluation today.
