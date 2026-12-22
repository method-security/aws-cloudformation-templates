# Method AWS Integration - CloudFormation Templates

This directory contains AWS CloudFormation templates for integrating your AWS accounts with Method's security posture evaluation platform.

## Available Templates

### 1. Single Account Deployment (`method-integration.yaml`)

Deploy the Method integration to a **single AWS account**.

**Use this when:**

- You want to integrate one AWS account
- You're testing the integration
- You don't use AWS Organizations
- You need a simple deployment

### 2. Organization Deployment (`method-stackset-template.yaml`)

Deploy the Method integration to **multiple AWS accounts** using CloudFormation StackSets.

**Use this when:**

- You use AWS Organizations
- You need to integrate multiple accounts (10s to 1000s)
- You want automatic deployment to new accounts
- You need centralized management

## Quick Start

### Single Account Deployment

**Using AWS CLI:**

```bash
aws cloudformation create-stack \
  --stack-name method-integration \
  --template-body file://method-integration.yaml \
  --parameters \
    ParameterKey=MethodClientId,ParameterValue=YOUR_CLIENT_ID \
    ParameterKey=MethodClientSecret,ParameterValue=YOUR_CLIENT_SECRET \
    ParameterKey=MethodDomain,ParameterValue=your.method.domain \
  --capabilities CAPABILITY_NAMED_IAM
```

**Using AWS Console:**

1. Navigate to CloudFormation in AWS Console
2. Click "Create stack" → "With new resources"
3. Upload `method-integration.yaml`
4. Fill in the parameters:
   - **MethodClientId**: Your OAuth2 Client ID from Method dashboard
   - **MethodClientSecret**: Your OAuth2 Client Secret from Method dashboard
   - **MethodDomain**: Your Method domain (do not include the 'https://')
5. Check "I acknowledge that AWS CloudFormation might create IAM resources with custom names"
6. Click "Create stack"

### StackSet Deployment (AWS Organizations)

**Prerequisites:**

1. Enable trusted access for CloudFormation StackSets:
   ```bash
   aws organizations enable-aws-service-access \
     --service-principal member.org.stacksets.cloudformation.amazonaws.com
   ```

**Deployment:**

```bash
# Create the StackSet
aws cloudformation create-stack-set \
  --stack-set-name method-integration-stackset \
  --template-body file://method-stackset-template.yaml \
  --parameters \
    ParameterKey=MethodClientId,ParameterValue=YOUR_CLIENT_ID \
    ParameterKey=MethodClientSecret,ParameterValue=YOUR_CLIENT_SECRET \
    ParameterKey=MethodDomain,ParameterValue=your.method.domain \
  --capabilities CAPABILITY_NAMED_IAM \
  --permission-model SERVICE_MANAGED \
  --auto-deployment Enabled=true,RetainStacksOnAccountRemoval=false

# Deploy to organizational units
aws cloudformation create-stack-instances \
  --stack-set-name method-integration-stackset \
  --deployment-targets OrganizationalUnitIds=ou-xxxx-xxxxxxxx \
  --regions us-east-1
```

## What Gets Created

Both templates create the following resources in each AWS account:

1. **IAM Role** (`MethodAssessmentRole`):

   - Allows Method's AWS account to assume the role. The exact principal is looked up from your Method instance
   - Attached policy: AWS managed `SecurityAudit` (read-only)
   - Protected by a unique external ID for security

2. **Lambda Function** (`MethodAPICallFunction`):

   - Registers the AWS account with Method's platform via OAuth2
   - Generates unique external ID for the IAM role
   - Only runs during stack creation/deletion
   - Python 3.11 runtime with embedded code (no external dependencies)

3. **Lambda Execution Role** (`MethodAPIHandlerLambdaExecutionRole`):

   - Minimal permissions for Lambda function
   - Only has CloudWatch Logs access

4. **Custom Resource** (`MethodAWSAccountIntegration`):
   - Orchestrates the registration process
   - Returns external ID to CloudFormation

## Parameters

### Required Parameters

| Parameter            | Description                                | Example              |
| -------------------- | ------------------------------------------ | -------------------- |
| `MethodClientId`     | OAuth2 Client ID from Method dashboard     | `abc123...`          |
| `MethodClientSecret` | OAuth2 Client Secret from Method dashboard | `secret456...`       |
| `MethodDomain`       | Your Method platform domain                | `your.method.domain` |

### Optional Parameters

| Parameter            | Description                     | Default                                                                    |
| -------------------- | ------------------------------- | -------------------------------------------------------------------------- |
| `ProviderName`       | Display name in Method platform | `Method AWS Integration` (single) or auto-generated per account (StackSet) |
| `IAMRoleName`        | Name of the IAM role to create  | `MethodAssessmentRole`                                                    |
| `MethodAWSAccountId` | Method's AWS Account ID         | `340350203523`                                                             |

## Outputs

After deployment, the stack provides these outputs:

| Output                     | Description                            | Use Case                         |
| -------------------------- | -------------------------------------- | -------------------------------- |
| `MethodIntegrationRoleArn` | ARN of the created IAM role            | Reference in other stacks        |
| `ExternalId`               | Unique external ID for role assumption | Provided automatically to Method |
| `ProviderId`               | Method platform provider ID            | Support/troubleshooting          |
| `ProviderName`             | Display name in Method                 | Verification                     |
| `RoleName`                 | Name of the IAM role                   | Quick reference                  |

## Obtaining Method Credentials

1. Log in to your Method platform account
2. Navigate to **Settings** → **API Credentials**
3. Click **Create OAuth2 Client**
4. Note your:
   - Client ID
   - Client Secret
   - Domain

## Security Considerations

### What Access Does Method Get?

- **Read-only access** via AWS managed `SecurityAudit` policy
- Cannot modify, create, or delete any resources
- Cannot access data within resources (e.g., S3 object contents, database data)
- All actions logged in CloudTrail

### How is Access Protected?

1. **External ID**: Unique 64-character string prevents confused deputy attacks
2. **Account restriction**: Only Method's AWS account can assume the role
3. **OAuth2 authentication**: Lambda validates credentials before registration
4. **Ephemeral credentials**: No long-lived access keys stored

### What Data is Transmitted?

- **During registration**: Account ID, role ARN sent to Method platform
- **During audits**: Read-only AWS API calls for security posture evaluation
- **No data exfiltration**: Method cannot access resource contents

## Monitoring and Validation

### Check Stack Status

```bash
aws cloudformation describe-stacks \
  --stack-name method-integration \
  --query 'Stacks[0].{Status:StackStatus,Reason:StackStatusReason}'
```

### View Stack Outputs

```bash
aws cloudformation describe-stacks \
  --stack-name method-integration \
  --query 'Stacks[0].Outputs'
```

### Check Lambda Logs

```bash
# Get log group name
aws logs describe-log-groups \
  --log-group-name-prefix /aws/lambda/method-integration

# View recent logs
aws logs tail /aws/lambda/method-integration-MethodAPICallFunction-XXXXX
```

### Verify Role Creation

```bash
aws iam get-role --role-name MethodAssessmentRole
```

## Updating the Integration

To update an existing deployment (e.g., change provider name):

```bash
aws cloudformation update-stack \
  --stack-name method-integration \
  --use-previous-template \
  --parameters \
    ParameterKey=MethodClientId,UsePreviousValue=true \
    ParameterKey=MethodClientSecret,UsePreviousValue=true \
    ParameterKey=MethodDomain,UsePreviousValue=true \
    ParameterKey=ProviderName,ParameterValue="New Provider Name" \
  --capabilities CAPABILITY_NAMED_IAM
```

Updates keep the existing external ID. Changing `IAMRoleName` or `MethodDomain` registers a new connection and removes the old one, so you must delegate the new connection to your Method Environments.

Stacks deployed from version 0.1.0 must first be updated to the current template with no parameter changes. Keep `IAMRoleName` set to its current value, because the default changed from `MethodIntegrationRole` to `MethodAssessmentRole`. Change parameters in a second update. Version 0.1.0 loses the external ID and deregisters the connection when a parameter such as the client secret or provider name changes.

## Removing the Integration

### Single Account

```bash
aws cloudformation delete-stack --stack-name method-integration
```

This will:

1. Deregister the provider from Method platform
2. Delete the IAM role
3. Delete the Lambda function and execution role
4. Remove all created resources

### StackSet

```bash
# Delete stack instances first
aws cloudformation delete-stack-instances \
  --stack-set-name method-integration-stackset \
  --deployment-targets OrganizationalUnitIds=ou-xxxx-xxxxxxxx \
  --regions us-east-1 \
  --no-retain-stacks

# Wait for instances to delete, then delete StackSet
aws cloudformation delete-stack-set \
  --stack-set-name method-integration-stackset
```

## Troubleshooting

### Stack Creation Fails with "No access token received"

**Cause:** Invalid OAuth2 credentials or incorrect Method domain

**Solution:**

1. Verify Client ID and Client Secret in Method dashboard
2. Ensure domain is correct (without `https://` prefix)
3. Check CloudWatch Logs for detailed error message

### Stack Creation Fails with "Role already exists"

**Cause:** IAM role name conflicts with existing role

**Solution:**

1. Either delete the existing role: `aws iam delete-role --role-name MethodAssessmentRole`
2. Or use a different role name by setting `IAMRoleName` parameter

### Lambda Function Times Out

**Cause:** Network connectivity issues or Method platform unavailable

**Solution:**

1. Check VPC configuration if Lambda is in a VPC
2. Verify internet connectivity
3. Check Method platform status
4. Review Lambda CloudWatch Logs

### StackSet Instances Fail to Deploy

**Cause:** Various (permissions, quotas, regional limitations)

**Solution:**

1. Check failed operations:
   ```bash
   aws cloudformation list-stack-set-operations \
     --stack-set-name method-integration-stackset
   ```
2. Check specific instance failure:
   ```bash
   aws cloudformation describe-stack-set-operation \
     --stack-set-name method-integration-stackset \
     --operation-id OPERATION_ID
   ```
3. Review CloudWatch Logs in the affected account

### "Unable to assume role" in Method Dashboard

**Cause:** External ID mismatch or role trust policy issue

**Solution:**

1. Verify external ID in stack outputs matches Method's records
2. Check role trust policy allows the trusted role ARN shown in Method's **Add Cloud Connection** form
3. Try redeploying the stack

## Best Practices

1. **Use StackSets for Organizations**: Centralized management and automatic deployment
2. **Tag Resources**: Add tags to stacks for cost tracking and organization
3. **Monitor Deployments**: Set up CloudWatch alarms for Lambda errors
4. **Version Control**: Store parameter files in version control (encrypt secrets)
5. **Test First**: Deploy to a non-production account first
6. **Document Deployments**: Keep track of which accounts have integration enabled

## Validation Before Production

1. **Lint the template**:

   ```bash
   cfn-lint method-integration.yaml
   ```

2. **Validate syntax**:

   ```bash
   aws cloudformation validate-template \
     --template-body file://method-integration.yaml
   ```

3. **Test in dev account**: Deploy and verify in non-production environment

4. **Check Method dashboard**: Confirm account appears with correct permissions

## Advanced Configuration

### Using with CloudFormation Nested Stacks

```yaml
Resources:
  MethodIntegration:
    Type: AWS::CloudFormation::Stack
    Properties:
      TemplateURL: https://s3.amazonaws.com/your-bucket/method-integration.yaml
      Parameters:
        MethodClientId: !Ref MethodClientId
        MethodClientSecret: !Ref MethodClientSecret
        MethodDomain: !Ref MethodDomain
```

### Custom Resource Naming

Add custom tags or names by modifying the IAMRoleName parameter:

```bash
--parameters \
  ParameterKey=IAMRoleName,ParameterValue=CustomMethodRole
```

### Adding SNS Notifications (Optional)

By default, stack events are available in the CloudFormation console and CloudTrail. If you want to receive real-time notifications via SNS, you can add a notification topic.

**Step 1: Create an SNS Topic (if you don't have one)**

```bash
# Create SNS topic
aws sns create-topic --name cloudformation-notifications

# Subscribe your email
aws sns subscribe \
  --topic-arn arn:aws:sns:us-east-1:123456789012:cloudformation-notifications \
  --protocol email \
  --notification-endpoint your-email@example.com
```

**Step 2: Deploy with SNS Notifications**

**Single Account:**

```bash
aws cloudformation create-stack \
  --stack-name method-integration \
  --template-body file://method-integration.yaml \
  --parameters \
    ParameterKey=MethodClientId,ParameterValue=YOUR_CLIENT_ID \
    ParameterKey=MethodClientSecret,ParameterValue=YOUR_CLIENT_SECRET \
    ParameterKey=MethodDomain,ParameterValue=your.method.domain \
  --capabilities CAPABILITY_NAMED_IAM \
  --notification-arns arn:aws:sns:us-east-1:123456789012:cloudformation-notifications
```

**StackSet:**

```bash
aws cloudformation create-stack-set \
  --stack-set-name method-integration-stackset \
  --template-body file://method-stackset-template.yaml \
  --parameters \
    ParameterKey=MethodClientId,ParameterValue=YOUR_CLIENT_ID \
    ParameterKey=MethodClientSecret,ParameterValue=YOUR_CLIENT_SECRET \
    ParameterKey=MethodDomain,ParameterValue=your.method.domain \
  --capabilities CAPABILITY_NAMED_IAM \
  --permission-model SERVICE_MANAGED \
  --notification-arns arn:aws:sns:us-east-1:123456789012:cloudformation-notifications
```

**What You'll Receive:**

SNS notifications will be sent for stack events:

- Stack creation started/completed
- Stack update started/completed
- Stack deletion started/completed
- Resource status changes
- Failure notifications with details

**Example Notification:**

```
StackId: arn:aws:cloudformation:us-east-1:123456789012:stack/method-integration/...
Timestamp: 2025-01-15T10:30:00.000Z
EventId: abc123...
LogicalResourceId: method-integration
ResourceStatus: CREATE_COMPLETE
ResourceStatusReason:
ResourceType: AWS::CloudFormation::Stack
```

## Support

For assistance:

- **CloudFormation issues**: Check stack events and CloudWatch Logs
- **Method platform issues**: Contact Method support with your Provider ID
- **Integration errors**: Review Lambda function logs

## Additional Resources

- [AWS CloudFormation Documentation](https://docs.aws.amazon.com/cloudformation/)
- [AWS CloudFormation StackSets](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/what-is-cfnstacksets.html)
- [Method Platform Documentation](https://docs.method.delivery)
- [Terraform Modules](../terraform/README.md) - Alternative deployment method

## License

See [LICENSE](../LICENSE) file in the repository root.
