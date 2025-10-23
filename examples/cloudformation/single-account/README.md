# CloudFormation Single Account Deployment Example

This example shows how to deploy the Method AWS integration to a single account using CloudFormation.

## Prerequisites

- AWS CLI configured with credentials
- Method OAuth2 credentials (Client ID, Client Secret, Domain)
- Permissions to create CloudFormation stacks, IAM roles, and Lambda functions

## Usage

### 1. Copy and customize the parameters file

```bash
cp parameters.json my-parameters.json
```

Edit `my-parameters.json` with your values:
- Replace `your-client-id-here` with your Method OAuth2 Client ID
- Replace `your-client-secret-here` with your Method OAuth2 Client Secret
- Replace `your-domain.method.delivery` with your Method domain
- Optionally customize `ProviderName` and `IAMRoleName`

### 2. Deploy the stack

```bash
aws cloudformation create-stack \
  --stack-name method-integration \
  --template-body file://../../../cloudformation/method-integration.yaml \
  --parameters file://my-parameters.json \
  --capabilities CAPABILITY_NAMED_IAM \
  --tags Key=Environment,Value=Production Key=ManagedBy,Value=CloudFormation
```

### 3. Monitor the deployment

```bash
# Watch stack events
aws cloudformation describe-stack-events \
  --stack-name method-integration \
  --max-items 10

# Check stack status
aws cloudformation describe-stacks \
  --stack-name method-integration \
  --query 'Stacks[0].StackStatus'
```

### 4. Retrieve outputs

```bash
aws cloudformation describe-stacks \
  --stack-name method-integration \
  --query 'Stacks[0].Outputs'
```

## Expected Outputs

```json
[
  {
    "OutputKey": "MethodIntegrationRoleArn",
    "OutputValue": "arn:aws:iam::123456789012:role/MethodIntegrationRole"
  },
  {
    "OutputKey": "ExternalId",
    "OutputValue": "unique-external-id-string"
  },
  {
    "OutputKey": "ProviderId",
    "OutputValue": "provider-uuid"
  },
  {
    "OutputKey": "ProviderName",
    "OutputValue": "Production AWS Account"
  },
  {
    "OutputKey": "RoleName",
    "OutputValue": "MethodIntegrationRole"
  }
]
```

## Updating the Stack

To update the stack (e.g., change provider name):

```bash
# Edit my-parameters.json with new values

aws cloudformation update-stack \
  --stack-name method-integration \
  --template-body file://../../../cloudformation/method-integration.yaml \
  --parameters file://my-parameters.json \
  --capabilities CAPABILITY_NAMED_IAM
```

## Optional: Adding SNS Notifications

To receive real-time notifications about stack events, add an SNS topic ARN during deployment:

```bash
# Create SNS topic (one-time setup)
aws sns create-topic --name cloudformation-notifications
aws sns subscribe \
  --topic-arn arn:aws:sns:us-east-1:123456789012:cloudformation-notifications \
  --protocol email \
  --notification-endpoint your-email@example.com

# Deploy with notifications
aws cloudformation create-stack \
  --stack-name method-integration \
  --template-body file://../../../cloudformation/method-integration.yaml \
  --parameters file://my-parameters.json \
  --capabilities CAPABILITY_NAMED_IAM \
  --notification-arns arn:aws:sns:us-east-1:123456789012:cloudformation-notifications
```

You'll receive email notifications for:
- Stack creation/update/deletion events
- Resource status changes
- Failure notifications with details

See the [CloudFormation README](../../../cloudformation/README.md#adding-sns-notifications-optional) for more details.

## Deleting the Stack

```bash
aws cloudformation delete-stack --stack-name method-integration

# Monitor deletion
aws cloudformation wait stack-delete-complete --stack-name method-integration
```

## Troubleshooting

### View Lambda logs

```bash
# Find the log group
aws logs describe-log-groups --log-group-name-prefix /aws/lambda/method-integration

# Tail the logs
aws logs tail /aws/lambda/method-integration-MethodAPICallFunction-XXXXX --follow
```

### Common Issues

**Stack creation fails immediately:**
- Check that your AWS credentials have sufficient permissions
- Verify the template path is correct

**Lambda function fails:**
- Check CloudWatch Logs for detailed error messages
- Verify Method credentials are correct
- Ensure Method domain doesn't include `https://` prefix

## Security Best Practices

1. **Don't commit credentials**: Add `my-parameters.json` to `.gitignore`
2. **Use AWS Secrets Manager**: Store credentials in Secrets Manager and reference them
3. **Enable CloudTrail**: Monitor all API calls made by the Method role
4. **Regular audits**: Review IAM role usage periodically

## Next Steps

After successful deployment:
1. Log in to Method dashboard
2. Verify your AWS account appears in the Providers list
3. Check that Method can successfully scan your account
4. Review security findings in the Method platform
