# Method AWS Integration Deployment Guide

## Template Architecture

Method's AWS integration follows a modular CloudFormation architecture with reusable nested stacks, similar to Datadog's proven approach:

### Template Structure
```
method-integration.yaml           # Main template (single account)
├── method-lambda-handler.yaml   # Shared Lambda function for external ID generation
└── method-iam-role.yaml         # Shared IAM role template

method-stackset-template.yaml    # StackSet template (organization-wide)
├── method-lambda-handler.yaml   # Same shared Lambda template  
└── method-iam-role.yaml         # Same shared IAM role template
```

## Deployment Options

### Option 1: Single Account Deployment

For deploying to a single AWS account:

```bash
aws cloudformation create-stack \
    --stack-name method-integration \
    --template-body file://method-integration.yaml \
    --parameters ParameterKey=MethodApiKey,ParameterValue=YOUR_API_KEY \
    --capabilities CAPABILITY_NAMED_IAM
```

**Prerequisites:**
- Templates must be in the same directory or uploaded to S3
- Requires `CAPABILITY_NAMED_IAM` for creating named IAM roles

### Option 2: Organization-Wide Deployment (Recommended)

For deploying across multiple accounts in an AWS Organization:

#### Step 1: Upload templates to S3
```bash
# Create S3 bucket for templates (one-time setup)
aws s3 mb s3://your-method-templates-bucket

# Upload shared templates  
aws s3 cp method-lambda-handler.yaml s3://your-method-templates-bucket/
aws s3 cp method-iam-role.yaml s3://your-method-templates-bucket/
aws s3 cp method-stackset-template.yaml s3://your-method-templates-bucket/
```

#### Step 2: Create StackSet
```bash
aws cloudformation create-stack-set \
    --stack-set-name method-integration-org \
    --template-url https://your-method-templates-bucket.s3.amazonaws.com/method-stackset-template.yaml \
    --parameters \
        ParameterKey=MethodApiKey,ParameterValue=YOUR_API_KEY \
        ParameterKey=MethodLambdaTemplateURL,ParameterValue=https://your-method-templates-bucket.s3.amazonaws.com/method-lambda-handler.yaml \
        ParameterKey=MethodRoleTemplateURL,ParameterValue=https://your-method-templates-bucket.s3.amazonaws.com/method-iam-role.yaml \
    --capabilities CAPABILITY_NAMED_IAM
```

#### Step 3: Deploy to Organization Units
```bash
# Deploy to entire organization
aws cloudformation create-stack-instances \
    --stack-set-name method-integration-org \
    --deployment-targets OrganizationalUnitIds=r-xxxx \
    --regions us-east-1 \
    --operation-preferences MaxConcurrentPercentage=100

# Or deploy to specific accounts
aws cloudformation create-stack-instances \
    --stack-set-name method-integration-org \
    --accounts 111111111111 222222222222 \
    --regions us-east-1
```

## What Gets Created

Each deployment creates:

1. **Method Integration Role** (`MethodIntegrationRole`)
   - Assumable by Method's AWS account (`340350203523`)
   - Attached AWS managed `SecurityAudit` policy
   - Protected by unique external ID

2. **Lambda Function** (`MethodAPICallFunction`)
   - Generates cryptographically secure external IDs
   - Handles CloudFormation lifecycle events
   - Ready for Method platform API integration

3. **Lambda Execution Role**
   - Basic execution permissions for the Lambda function

## Security Features

- **External ID Protection**: Each account gets a unique 64-character external ID
- **Read-Only Access**: Only `SecurityAudit` policy attached (no write permissions)
- **Cross-Account Boundaries**: Strict account isolation with external ID validation
- **Audit Trail**: All role assumptions logged in CloudTrail

## Output Values

After successful deployment, each stack outputs:

- `MethodIntegrationRoleArn`: ARN of the created role (provide to Method)
- `ExternalId`: Unique external ID (provide to Method)  
- `AccountId`: AWS account ID
- `RoleName`: Name of the created role

## Method Platform Integration

After deployment, provide Method with:
1. **Role ARN**: From stack output `MethodIntegrationRoleArn`
2. **External ID**: From stack output `ExternalId`
3. **Account ID**: From stack output `AccountId`

Method will use these credentials to perform security posture evaluations of your AWS accounts.

## Troubleshooting

### Common Issues

1. **Template not found**: Ensure S3 URLs are publicly accessible or bucket policies allow access
2. **IAM permissions**: Deployment user needs `iam:CreateRole`, `iam:AttachRolePolicy` permissions
3. **StackSet permissions**: Organization management account needs StackSet service role configured

### Verification Commands

```bash
# Verify role was created
aws iam get-role --role-name MethodIntegrationRole

# Test role assumption (from Method's account)
aws sts assume-role \
    --role-arn arn:aws:iam::YOUR_ACCOUNT:role/MethodIntegrationRole \
    --role-session-name test-session \
    --external-id YOUR_EXTERNAL_ID

# List stack outputs
aws cloudformation describe-stacks \
    --stack-name method-integration \
    --query 'Stacks[0].Outputs'
```

## Template Customization

### Custom Role Name
```yaml
Parameters:
  IAMRoleName: "MyCustomMethodRole"
```

### Additional Permissions
To add custom permissions, modify `method-iam-role.yaml`:

```yaml
Resources:
  MethodIntegrationRole:
    Properties:
      Policies:
        - PolicyName: CustomMethodPermissions
          PolicyDocument:
            Version: 2012-10-17
            Statement:
              - Effect: Allow
                Action:
                  - "custom:permission"
                Resource: "*"
```

## Best Practices

1. **Use StackSets** for organization-wide deployments
2. **Store templates in S3** for better version control and reliability  
3. **Tag resources** for cost allocation and governance
4. **Test in non-production** accounts first
5. **Monitor CloudTrail** for role assumption events
6. **Rotate external IDs** periodically by updating stacks

## Support

For deployment issues or questions:
- Check AWS CloudFormation events for detailed error messages
- Ensure proper IAM permissions for deployment user/role
- Verify S3 template URLs are accessible
- Contact Method support with stack outputs for integration assistance