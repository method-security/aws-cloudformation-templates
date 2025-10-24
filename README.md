# Method AWS Integration

[![License](https://img.shields.io/badge/License-Apache%202.0-blue.svg)](LICENSE)

Official AWS integration templates for [Method](https://method.security) - a comprehensive security posture evaluation platform for cloud infrastructure.

## Overview

This repository provides infrastructure-as-code templates to integrate your AWS accounts with Method's security platform. Method provides continuous security posture evaluation, compliance monitoring, and actionable remediation guidance for your AWS infrastructure.

## What is Method?

Method is a cybersecurity platform that:

- **Evaluates** your AWS security posture continuously
- **Identifies** misconfigurations and security risks
- **Prioritizes** findings based on impact and exploitability
- **Provides** actionable remediation guidance
- **Monitors** compliance with industry frameworks (CIS, PCI-DSS, HIPAA, etc.)

## What This Integration Does

This integration creates:

- **Read-only IAM role** with AWS-managed SecurityAudit permissions
- **Secure cross-account access** from Method's platform using unique external IDs
- **Automatic registration** with Method's platform via OAuth2
- **No data exfiltration** - Method only reads AWS API metadata, not resource contents

## Quick Start

Choose your preferred deployment method:

### Option 1: CloudFormation (AWS Native)

```bash
# Single account deployment
aws cloudformation create-stack \
  --stack-name method-integration \
  --template-body file://cloudformation/method-integration.yaml \
  --parameters \
    ParameterKey=MethodClientId,ParameterValue=YOUR_CLIENT_ID \
    ParameterKey=MethodClientSecret,ParameterValue=YOUR_CLIENT_SECRET \
    ParameterKey=MethodDomain,ParameterValue=your-domain.method.delivery \
  --capabilities CAPABILITY_NAMED_IAM
```

[**→ CloudFormation Documentation**](cloudformation/README.md)

### Option 2: Terraform (Infrastructure as Code)

```hcl
module "method_integration" {
  source = "github.com/method-security/aws-cloudformation-templates//terraform/single-account?ref=v1.0.0"

  method_client_id     = var.method_client_id
  method_client_secret = var.method_client_secret
  method_domain        = "your-domain.method.delivery"
}
```

[**→ Terraform Documentation**](terraform/README.md)

## Repository Structure

```
├── cloudformation/           # CloudFormation templates
│   ├── method-integration.yaml              # Single account
│   └── method-stackset-template.yaml        # Organization-wide
│
├── terraform/                # Terraform modules
│   ├── single-account/                      # Single account module
│   └── stackset/                            # Organization-wide module
│
└── examples/                 # Working examples
    ├── cloudformation/                      # CloudFormation examples
    └── terraform/                           # Terraform examples
```

## Deployment Options

### Single Account vs. Organization-Wide

| Feature                         | Single Account              | Organization-Wide (StackSet)  |
| ------------------------------- | --------------------------- | ----------------------------- |
| **Accounts**                    | One                         | Multiple (10s to 1000s)       |
| **Best For**                    | Testing, single AWS account | Enterprise, AWS Organizations |
| **Management**                  | Per-account                 | Centralized                   |
| **Auto-deploy to new accounts** | No                          | Yes (SERVICE_MANAGED mode)    |
| **Complexity**                  | Low                         | Medium                        |
| **Deployment Time**             | 5-10 minutes                | Varies by account count       |

### CloudFormation vs. Terraform

| Feature              | CloudFormation       | Terraform                       |
| -------------------- | -------------------- | ------------------------------- |
| **Best For**         | AWS-native workflows | Multi-cloud, IaC workflows      |
| **Prerequisites**    | AWS CLI              | Terraform, AWS Provider         |
| **State Management** | AWS-managed          | Remote state (S3, TF Cloud)     |
| **Compliance**       | AWS native           | Popular in regulated industries |

## Prerequisites

### Required for All Methods

- AWS account(s) with admin privileges
- Method platform account ([Sign up](https://method.security))
- Method OAuth2 credentials:
  - Client ID
  - Client Secret
  - Domain (e.g., `yourcompany.method.delivery`)

### For Organization-Wide Deployment

- AWS Organizations enabled
- CloudFormation StackSets trusted access enabled
- Management account credentials

## Getting Method Credentials

1. Sign up for Method at [method.security](https://method.security)
2. Log in to your Method dashboard
3. Navigate to **Settings** → **API Credentials**
4. Click **Create OAuth2 Client**
5. Save your Client ID, Client Secret, and Domain

## Security & Permissions

### What Access Does Method Get?

- **Read-only access** via AWS-managed `SecurityAudit` policy
- **No write permissions** - cannot modify, create, or delete resources
- **Metadata only** - cannot access data within resources (e.g., S3 objects, database records)
- **Full audit trail** - all actions logged in CloudTrail

### Security Features

- ✅ **External ID protection** - Unique 64-character external ID per account
- ✅ **OAuth2 authentication** - Secure platform registration
- ✅ **No long-lived credentials** - Temporary session tokens only
- ✅ **Principle of least privilege** - Read-only AWS-managed policy
- ✅ **Cross-account access** - Method's AWS account ID is fixed (340350203523)
- ✅ **Open source** - Full transparency of deployed resources

### Compliance

This integration is designed for use in regulated environments:

- **SOC 2** - Audit trail via CloudTrail
- **HIPAA** - No PHI/PII access
- **PCI-DSS** - Read-only, external ID protection
- **FedRAMP** - Government-friendly architecture

## Detailed Documentation

### CloudFormation Deployment

- [CloudFormation Overview](cloudformation/README.md)
- [Single Account Example](examples/cloudformation/single-account/README.md)
- [StackSet Example](examples/cloudformation/stackset/README.md)

### Terraform Deployment

- [Terraform Modules Overview](terraform/README.md)
- [Single Account Module](terraform/single-account/README.md)
- [StackSet Module](terraform/stackset/README.md)
- [Single Account Example](examples/terraform/single-account/README.md)
- [StackSet Example](examples/terraform/stackset/README.md)

## Common Use Cases

### Use Case 1: Test Method in Dev Account

**Goal:** Evaluate Method in a non-production account

**Solution:** Use CloudFormation single-account deployment

```bash
cd examples/cloudformation/single-account
cp parameters.json my-parameters.json
# Edit my-parameters.json
aws cloudformation create-stack --stack-name method-integration --template-body file://../../../cloudformation/method-integration.yaml --parameters file://my-parameters.json --capabilities CAPABILITY_NAMED_IAM
```

### Use Case 2: Deploy to Entire Organization

**Goal:** Integrate all AWS accounts for comprehensive security monitoring

**Solution:** Use Terraform StackSet module with SERVICE_MANAGED mode

```bash
cd examples/terraform/stackset
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your OU IDs
terraform init
terraform apply
```

### Use Case 3: Gradual Rollout to Organization

**Goal:** Test in dev, then expand to staging, then production

**Solution:** Use Terraform StackSet with phased OU additions

```hcl
# Phase 1: Dev OU only
organizational_unit_ids = ["ou-dev-xxxxxxxx"]

# Phase 2: Add staging (update and reapply)
organizational_unit_ids = ["ou-dev-xxxxxxxx", "ou-staging-xxxxxxxx"]

# Phase 3: Add production (update and reapply)
organizational_unit_ids = ["ou-dev-xxxxxxxx", "ou-staging-xxxxxxxx", "ou-prod-xxxxxxxx"]
```

### Use Case 4: Terraform-Only Shop

**Goal:** Integrate Method using only Terraform (no manual CloudFormation)

**Solution:** Use Terraform modules (they deploy CloudFormation under the hood)

```hcl
module "method_integration" {
  source = "./terraform/single-account"

  method_client_id     = var.method_client_id
  method_client_secret = var.method_client_secret
  method_domain        = var.method_domain
}
```

## Troubleshooting

### Common Issues

| Issue                                 | Solution                                                    |
| ------------------------------------- | ----------------------------------------------------------- |
| **"No access token received"**        | Verify Method credentials and domain (no `https://` prefix) |
| **"Role already exists"**             | Delete existing role or change `IAMRoleName` parameter      |
| **Lambda timeout**                    | Check network connectivity, VPC configuration               |
| **StackSet instances fail**           | Check CloudWatch Logs in target accounts                    |
| **"Unable to assume role" in Method** | Verify external ID matches, check role trust policy         |

### Getting Help

- **CloudFormation issues**: Check stack events in AWS Console
- **Lambda errors**: Review CloudWatch Logs for the Lambda function
- **Method platform issues**: Contact support@method.security
- **Terraform issues**: Check `terraform plan` output and state

### Debug Commands

```bash
# CloudFormation stack status
aws cloudformation describe-stacks --stack-name method-integration

# CloudFormation stack events
aws cloudformation describe-stack-events --stack-name method-integration --max-items 20

# Lambda logs
aws logs tail /aws/lambda/method-integration-MethodAPICallFunction-XXXXX --follow

# IAM role verification
aws iam get-role --role-name MethodIntegrationRole

# Terraform state
terraform show
terraform state list
```

## Updating the Integration

Both CloudFormation and Terraform support updates:

**CloudFormation:**

```bash
aws cloudformation update-stack \
  --stack-name method-integration \
  --use-previous-template \
  --parameters ParameterKey=ProviderName,ParameterValue="New Name" \
  --capabilities CAPABILITY_NAMED_IAM
```

**Terraform:**

```bash
# Edit terraform.tfvars with new values
terraform plan
terraform apply
```

## Removing the Integration

**CloudFormation:**

```bash
aws cloudformation delete-stack --stack-name method-integration
```

**Terraform:**

```bash
terraform destroy
```

This will:

- Deregister the provider from Method platform
- Delete the IAM role and Lambda function
- Remove all created resources

## Publishing to Terraform Registry

To publish these modules to the Terraform Registry:

1. **Rename repository** to `terraform-aws-method-integration`
2. **Create release tags** following semantic versioning (v1.0.0, v1.1.0, etc.)
3. **Connect to Terraform Registry** at registry.terraform.io
4. **Registry will auto-publish** on new tags

Then customers can use:

```hcl
module "method_integration" {
  source  = "method/integration/aws"
  version = "1.0.0"

  method_client_id     = var.method_client_id
  method_client_secret = var.method_client_secret
  method_domain        = var.method_domain
}
```

## Contributing

We welcome contributions! This is an open-source project maintained by Method.

### How to Contribute

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Make your changes
4. Test thoroughly
5. Commit your changes (`git commit -m 'Add amazing feature'`)
6. Push to the branch (`git push origin feature/amazing-feature`)
7. Open a Pull Request

### Development Guidelines

- **Lint CloudFormation**: Run `cfn-lint cloudformation/*.yaml` before committing
- **Test Terraform**: Run `terraform validate` and `terraform plan`
- **Update documentation**: Keep READMEs in sync with code changes
- **Add examples**: Include working examples for new features
- **Follow conventions**: Match existing code style and structure

### Reporting Issues

Found a bug or have a feature request?

1. Check [existing issues](https://github.com/method-security/aws-cloudformation-templates/issues)
2. If not found, [create a new issue](https://github.com/method-security/aws-cloudformation-templates/issues/new)
3. Include:
   - Clear description
   - Steps to reproduce (for bugs)
   - Expected vs actual behavior
   - CloudFormation/Terraform version
   - Relevant logs (redact sensitive info)

## FAQ

### Is this free to use?

The templates are open source and free to use. Method platform pricing is available at [method.delivery/pricing](https://method.delivery/pricing).

### Can I use this in production?

Yes! These templates are production-ready and used by Method customers in regulated industries.

### What AWS regions are supported?

All commercial AWS regions. GovCloud and China regions may require modifications.

### Can Method access my data?

No. Method only has read-only access to AWS API metadata (configurations, settings, policies). It cannot access data within resources like S3 objects, database records, or EC2 instance contents.

### How often does Method scan my accounts?

Method performs continuous monitoring with scans typically running every few hours. Frequency may vary based on your subscription plan.

### Can I customize the IAM role permissions?

Yes, but it's not recommended. The AWS-managed SecurityAudit policy is designed for security auditing tools and is regularly updated by AWS. Reducing permissions may break Method's functionality.

### What if I use AWS Control Tower?

These templates work with AWS Control Tower. Use the StackSet deployment to target Control Tower OUs.

### Can I deploy to AWS GovCloud?

Yes, with modifications. Change the `MethodAWSAccountId` parameter to Method's GovCloud account ID (contact Method support for details).

## Support

### Community Support

- [GitHub Issues](https://github.com/method-security/aws-cloudformation-templates/issues) - Bug reports and feature requests
- [GitHub Discussions](https://github.com/method-security/aws-cloudformation-templates/discussions) - Questions and community help

### Method Support

- **Email**: support@method.security
- **Documentation**: [docs.method.delivery](https://docs.method.delivery)

## License

This project is licensed under the Apache License 2.0 - see the [LICENSE](LICENSE) file for details.

## Acknowledgments

- Built with ❤️ by the Method team
- Thanks to all contributors
- AWS CloudFormation and Terraform communities

---

**Ready to secure your AWS infrastructure?**

[Sign up for Method](https://method.security) | [Read the Docs](cloudformation/README.md) | [View Examples](examples/)
