# Security Policy

## Reporting Security Vulnerabilities

The Method team takes security seriously. We appreciate your efforts to responsibly disclose your findings.

### How to Report a Security Vulnerability

**Please do NOT report security vulnerabilities through public GitHub issues.**

Instead, please report security vulnerabilities by emailing:

**security@method.security**

Please include the following information in your report:

- Type of issue (e.g., template misconfiguration, privilege escalation, etc.)
- Full paths of source file(s) related to the issue
- Location of the affected source code (tag/branch/commit or direct URL)
- Step-by-step instructions to reproduce the issue
- Proof-of-concept or exploit code (if possible)
- Impact of the issue, including how an attacker might exploit it

### What to Expect

1. **Acknowledgment**: We will acknowledge receipt of your vulnerability report within 48 hours
2. **Assessment**: We will investigate and assess the vulnerability
3. **Updates**: We will keep you informed of our progress
4. **Resolution**: We will work on a fix and coordinate disclosure timing with you
5. **Credit**: We will acknowledge your contribution (unless you prefer to remain anonymous)

### Disclosure Policy

- We ask that you give us a reasonable amount of time to fix the issue before public disclosure
- We will work with you to understand and resolve the issue quickly
- We will publicly acknowledge your responsible disclosure once the issue is resolved (with your permission)

## Security Best Practices

### For Template Users

When deploying these templates:

1. **Credentials Management**
   - Never commit AWS credentials or Method OAuth2 credentials to version control
   - Use AWS Secrets Manager or Parameter Store for sensitive values
   - Rotate credentials regularly

2. **IAM Permissions**
   - Review the IAM role permissions before deployment
   - Use the AWS-managed SecurityAudit policy (read-only)
   - Monitor CloudTrail logs for role usage

3. **External ID**
   - Each account gets a unique external ID from Method platform
   - Never share external IDs publicly
   - The external ID is automatically generated during deployment

4. **CloudFormation Stacks**
   - Deploy to non-production accounts first
   - Review stack events for any errors
   - Use stack policies to prevent accidental updates to critical resources

5. **Network Security**
   - Lambda functions use VPC endpoints if deployed in VPC
   - All API calls use HTTPS
   - Review security group rules if applicable

### Template Security Features

These templates implement security best practices:

- ✅ **Read-only access**: Uses AWS-managed SecurityAudit policy
- ✅ **External ID**: Unique external ID per deployment for cross-account security
- ✅ **Least privilege**: Minimal permissions required for operation
- ✅ **No long-lived credentials**: Uses temporary session tokens via AssumeRole
- ✅ **Audit trail**: All actions logged in CloudTrail
- ✅ **NoEcho parameters**: Sensitive parameters masked in CloudFormation console
- ✅ **Deletion protection**: Proper deletion policies for resources

### Known Security Considerations

1. **IAM Role Trust**
   - The IAM role trusts the exact role reported by your Method instance, or Method's AWS account ID (340350203523) if the instance does not report one
   - External ID provides additional security
   - You can delete the stack at any time to revoke access

2. **Lambda Execution**
   - Lambda function has minimal permissions: CloudWatch Logs and `iam:GetRole`, used to keep the external ID across updates
   - Function only runs during stack create/update/delete
   - No persistent compute resources

3. **API Calls**
   - OAuth2 authentication with Method platform
   - Client credentials never logged or exposed
   - All API calls over HTTPS

## Security Updates

We will announce security updates through:

- GitHub Security Advisories
- Release notes with security tag
- Direct notification to users via Method platform (for critical issues)

## Supported Versions

We support the latest version of the templates. Please ensure you're using the most recent release.

| Version | Supported          |
| ------- | ------------------ |
| Latest  | ✅ Yes             |
| Older   | ⚠️ Best effort     |

We recommend always using the latest version to get security updates.

## Compliance

These templates are designed for use in regulated environments:

- **SOC 2**: Audit trail via CloudTrail
- **HIPAA**: No PHI/PII access capabilities
- **PCI-DSS**: Read-only access with external ID protection
- **FedRAMP**: Architecture suitable for government use

## Security Resources

- [AWS Security Best Practices](https://aws.amazon.com/security/best-practices/)
- [CloudFormation Security](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/security.html)
- [IAM Best Practices](https://docs.aws.amazon.com/IAM/latest/UserGuide/best-practices.html)
- [Method Platform Security](https://method.security)

## Contact

For security concerns or questions:

- **Security issues**: security@method.security
- **General support**: support@method.security
- **Documentation**: https://docs.method.delivery

Thank you for helping keep Method AWS integration templates secure!
