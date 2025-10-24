# CloudFormation StackSet Deployment Example

This example shows how to deploy the Method AWS integration to multiple accounts using CloudFormation StackSets.

## Prerequisites

- AWS CLI configured with credentials in the **management account**
- Method OAuth2 credentials (Client ID, Client Secret, Domain)
- AWS Organizations enabled
- CloudFormation StackSets trusted access enabled
- Permissions to create StackSets in the management account

## Setup

### 1. Enable CloudFormation StackSets in your organization

```bash
aws organizations enable-aws-service-access \
  --service-principal member.org.stacksets.cloudformation.amazonaws.com
```

### 2. Copy and customize the parameters file

```bash
cp parameters.json my-parameters.json
```

Edit `my-parameters.json` with your values:

- Replace `your-client-id-here` with your Method OAuth2 Client ID
- Replace `your-client-secret-here` with your Method OAuth2 Client Secret
- Replace `your.method.domain` with your Method domain
- Leave `ProviderName` empty to auto-generate per-account names

## Deployment Options

### Option A: Deploy to Specific Organizational Units (Recommended)

**1. Create the StackSet:**

```bash
aws cloudformation create-stack-set \
  --stack-set-name method-integration-stackset \
  --template-body file://../../../cloudformation/method-stackset-template.yaml \
  --parameters file://my-parameters.json \
  --capabilities CAPABILITY_NAMED_IAM \
  --permission-model SERVICE_MANAGED \
  --auto-deployment Enabled=true,RetainStacksOnAccountRemoval=false \
  --tags Key=Environment,Value=Production Key=ManagedBy,Value=CloudFormation
```

**2. Deploy to organizational units:**

```bash
# Replace with your OU IDs
aws cloudformation create-stack-instances \
  --stack-set-name method-integration-stackset \
  --deployment-targets OrganizationalUnitIds=ou-xxxx-xxxxxxxx,ou-yyyy-yyyyyyyy \
  --regions us-east-1 \
  --operation-preferences \
    FailureToleranceCount=1,MaxConcurrentCount=5,RegionConcurrencyType=PARALLEL
```

### Option B: Deploy to Specific Accounts (SELF_MANAGED)

**1. Ensure execution roles exist in target accounts:**

See [AWS documentation](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/stacksets-prereqs-self-managed.html) for setting up the required roles.

**2. Create the StackSet:**

```bash
aws cloudformation create-stack-set \
  --stack-set-name method-integration-stackset \
  --template-body file://../../../cloudformation/method-stackset-template.yaml \
  --parameters file://my-parameters.json \
  --capabilities CAPABILITY_NAMED_IAM \
  --permission-model SELF_MANAGED
```

**3. Deploy to specific accounts:**

```bash
aws cloudformation create-stack-instances \
  --stack-set-name method-integration-stackset \
  --accounts 123456789012 234567890123 345678901234 \
  --regions us-east-1 \
  --operation-preferences \
    FailureToleranceCount=0,MaxConcurrentCount=3,RegionConcurrencyType=SEQUENTIAL
```

## Multi-Region Deployment

To deploy to multiple regions:

```bash
aws cloudformation create-stack-instances \
  --stack-set-name method-integration-stackset \
  --deployment-targets OrganizationalUnitIds=ou-xxxx-xxxxxxxx \
  --regions us-east-1 us-west-2 eu-west-1 \
  --operation-preferences \
    FailureToleranceCount=2,MaxConcurrentCount=5,RegionConcurrencyType=PARALLEL
```

## Monitoring Deployment

### Check StackSet status

```bash
aws cloudformation describe-stack-set \
  --stack-set-name method-integration-stackset
```

### List all stack instances

```bash
aws cloudformation list-stack-instances \
  --stack-set-name method-integration-stackset
```

### Check specific instance status

```bash
aws cloudformation describe-stack-instance \
  --stack-set-name method-integration-stackset \
  --stack-instance-account 123456789012 \
  --stack-instance-region us-east-1
```

### Monitor operations

```bash
# List all operations
aws cloudformation list-stack-set-operations \
  --stack-set-name method-integration-stackset

# Get operation details
aws cloudformation describe-stack-set-operation \
  --stack-set-name method-integration-stackset \
  --operation-id OPERATION_ID
```

## Updating the StackSet

### Update the StackSet template or parameters

```bash
aws cloudformation update-stack-set \
  --stack-set-name method-integration-stackset \
  --template-body file://../../../cloudformation/method-stackset-template.yaml \
  --parameters file://my-parameters.json \
  --capabilities CAPABILITY_NAMED_IAM \
  --operation-preferences \
    FailureToleranceCount=1,MaxConcurrentCount=10,RegionConcurrencyType=PARALLEL
```

### Add new accounts/OUs

```bash
aws cloudformation create-stack-instances \
  --stack-set-name method-integration-stackset \
  --deployment-targets OrganizationalUnitIds=ou-zzzz-zzzzzzzz \
  --regions us-east-1
```

## Optional: Adding SNS Notifications

To receive notifications about StackSet operations, add an SNS topic during StackSet creation:

```bash
# Create SNS topic (one-time setup)
aws sns create-topic --name stackset-notifications
aws sns subscribe \
  --topic-arn arn:aws:sns:us-east-1:123456789012:stackset-notifications \
  --protocol email \
  --notification-endpoint ops-team@example.com

# Create StackSet with notifications
aws cloudformation create-stack-set \
  --stack-set-name method-integration-stackset \
  --template-body file://../../../cloudformation/method-stackset-template.yaml \
  --parameters file://my-parameters.json \
  --capabilities CAPABILITY_NAMED_IAM \
  --permission-model SERVICE_MANAGED \
  --auto-deployment Enabled=true,RetainStacksOnAccountRemoval=false \
  --notification-arns arn:aws:sns:us-east-1:123456789012:stackset-notifications
```

You'll receive notifications for:

- StackSet operation start/completion
- Stack instance creation/updates across accounts
- Operation failures with account-specific details
- Drift detection results

**Note:** Notifications are sent from the management account. For per-account stack events, consider using EventBridge rules in each target account.

See the [CloudFormation README](../../../cloudformation/README.md#adding-sns-notifications-optional) for more details.

## Removing the Integration

### Delete stack instances first

```bash
# Delete instances from specific OUs
aws cloudformation delete-stack-instances \
  --stack-set-name method-integration-stackset \
  --deployment-targets OrganizationalUnitIds=ou-xxxx-xxxxxxxx \
  --regions us-east-1 \
  --no-retain-stacks

# Or delete specific account instances
aws cloudformation delete-stack-instances \
  --stack-set-name method-integration-stackset \
  --accounts 123456789012 234567890123 \
  --regions us-east-1 \
  --no-retain-stacks
```

### Wait for deletion to complete

```bash
# Monitor the operation
aws cloudformation list-stack-set-operations \
  --stack-set-name method-integration-stackset \
  --query "Summaries[0].{Status:Status,Action:Action,Id:OperationId}"
```

### Delete the StackSet

```bash
aws cloudformation delete-stack-set \
  --stack-set-name method-integration-stackset
```

## Troubleshooting

### View failed operations

```bash
aws cloudformation list-stack-set-operations \
  --stack-set-name method-integration-stackset \
  --query "Summaries[?Status=='FAILED']"
```

### Check instance failure details

```bash
aws cloudformation describe-stack-set-operation \
  --stack-set-name method-integration-stackset \
  --operation-id OPERATION_ID \
  --query "StackSetOperation.{Status:Status,StatusReason:StatusReason}"
```

### View logs in target account

Switch to the target account and check:

```bash
# Check stack events
aws cloudformation describe-stack-events \
  --stack-name StackSet-method-integration-stackset-XXXXXX

# Check Lambda logs
aws logs tail /aws/lambda/StackSet-method-integration-stackset-XXXXXX --follow
```

### Common Issues

**StackSet creation fails with "Service-managed permission model requires Organizations access":**

- Ensure you've enabled trusted access (see Setup step 1)
- Verify you're in the management account

**Stack instances fail with "Role name already exists":**

- An existing IAM role conflicts with `MethodIntegrationRole`
- Either delete the existing role or use a different `IAMRoleName` parameter

**Deployment is slow:**

- Increase `MaxConcurrentCount` in operation preferences
- Use `RegionConcurrencyType=PARALLEL` for faster multi-region deployment

**Some instances succeed, others fail:**

- Check failed instances individually using `describe-stack-instance`
- Review CloudWatch Logs in failed accounts
- Common causes: account limits, regional restrictions, network issues

## Best Practices

1. **Start small**: Test with a single OU or account first
2. **Phased rollout**: Deploy to dev/test environments before production
3. **Monitor operations**: Watch for failures during initial rollout
4. **Set appropriate concurrency**: Balance speed with stability
5. **Enable auto-deployment**: Automatically deploy to new accounts (SERVICE_MANAGED)
6. **Use operation preferences**: Configure failure tolerance for large deployments
7. **Tag everything**: Use tags for cost tracking and organization

## Operation Preferences Guide

| Preference              | Description                                | Recommended Value                             |
| ----------------------- | ------------------------------------------ | --------------------------------------------- |
| `FailureToleranceCount` | Accounts that can fail before stopping     | `1-2` for testing, `5-10%` for production     |
| `MaxConcurrentCount`    | Concurrent deployments                     | `5-10` for stability, `20-50` for speed       |
| `RegionConcurrencyType` | Deploy regions sequentially or in parallel | `SEQUENTIAL` for safety, `PARALLEL` for speed |

## Advanced Examples

### Gradual rollout

```bash
# Phase 1: Dev OU
aws cloudformation create-stack-instances \
  --stack-set-name method-integration-stackset \
  --deployment-targets OrganizationalUnitIds=ou-dev-xxxxxxxx \
  --regions us-east-1 \
  --operation-preferences MaxConcurrentCount=2

# Phase 2: Test OU (after validation)
aws cloudformation create-stack-instances \
  --stack-set-name method-integration-stackset \
  --deployment-targets OrganizationalUnitIds=ou-test-xxxxxxxx \
  --regions us-east-1

# Phase 3: Production OUs (after validation)
aws cloudformation create-stack-instances \
  --stack-set-name method-integration-stackset \
  --deployment-targets OrganizationalUnitIds=ou-prod-xxxxxxxx \
  --regions us-east-1 \
  --operation-preferences FailureToleranceCount=5,MaxConcurrentCount=10
```

### Multi-region with different operation preferences

```bash
# Deploy to primary region first (sequential)
aws cloudformation create-stack-instances \
  --stack-set-name method-integration-stackset \
  --deployment-targets OrganizationalUnitIds=ou-xxxx-xxxxxxxx \
  --regions us-east-1 \
  --operation-preferences MaxConcurrentCount=3,RegionConcurrencyType=SEQUENTIAL

# Then deploy to other regions in parallel
aws cloudformation create-stack-instances \
  --stack-set-name method-integration-stackset \
  --deployment-targets OrganizationalUnitIds=ou-xxxx-xxxxxxxx \
  --regions us-west-2 eu-west-1 ap-southeast-1 \
  --operation-preferences MaxConcurrentCount=10,RegionConcurrencyType=PARALLEL
```

## Next Steps

After successful deployment:

1. Log in to Method dashboard
2. Verify all accounts appear in the Providers list
3. Check that Method can successfully scan all accounts
4. Review security findings across your organization
5. Set up alerts for new security issues

## Support

For assistance:

- **StackSet deployment issues**: Check AWS CloudFormation console and logs
- **Account-specific failures**: Check CloudWatch Logs in the affected account
- **Method platform issues**: Contact Method support
