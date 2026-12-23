# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- CONTRIBUTING.md with comprehensive contribution guidelines
- CODE_OF_CONDUCT.md with community standards
- SECURITY.md with security vulnerability reporting process
- CHANGELOG.md for tracking version history
- Support for Method installations that assume the integration role directly
- Tests for the registration Lambda

### Changed

- Updated GitHub repository references from `method` to `method-security` organization
- **Default role name is now `MethodAssessmentRole`.** To keep an existing connection when upgrading, set `IAMRoleName` (`iam_role_name` in Terraform) to `MethodIntegrationRole` unless you already set your own name. Otherwise the role is replaced and the new connection must be delegated again
- The integration role now trusts the exact role reported by the Method instance instead of the whole Method account
- The registration Lambda can now call `iam:GetRole`

### Fixed

- Stack updates no longer blank the external ID or deregister the connection. Update existing stacks to this version before changing any parameters
- Changing `ProviderName` now updates the name in Method

## [0.1.0] - 2025-10-24

### Added

- Documentation and OU configuration improvements
- S3 publishing workflow for CloudFormation templates
- Comprehensive Terraform modules for single-account and StackSet deployments
- CloudFormation templates for single-account and organization-wide deployment
- Complete example configurations for both CloudFormation and Terraform
- Automated CI/CD workflows for linting, validation, and security scanning
- Comprehensive README with usage examples and troubleshooting guide
- Support for AWS Organizations with CloudFormation StackSets
- OAuth2 integration with Method platform
- Read-only IAM role with SecurityAudit policy
- Unique external ID generation per deployment
- Automated provider registration/deregistration with Method platform

### Changed

- Consolidated nested stacks into single templates for better maintainability
- Improved Lambda function for Method API integration
- Enhanced error handling and logging

### Fixed

- CloudFormation linting issues
- Default parameter values
- OU targeting for StackSet deployments

## Release Types

We use semantic versioning:

- **Major** (x.0.0): Breaking changes that require user action
- **Minor** (0.x.0): New features, backwards compatible
- **Patch** (0.0.x): Bug fixes, backwards compatible

## How to Update

### CloudFormation

```bash
aws cloudformation update-stack \
  --stack-name method-integration \
  --template-url https://s3.amazonaws.com/your-bucket/aws/latest/method-integration.yaml \
  --capabilities CAPABILITY_NAMED_IAM
```

### Terraform

```bash
# Update the version in your module source
module "method_integration" {
  source = "github.com/method-security/aws-cloudformation-templates//terraform/single-account?ref=vX.Y.Z"
  ...
}

# Then apply
terraform init -upgrade
terraform plan
terraform apply
```

## Support

- Report bugs via [GitHub Issues](https://github.com/method-security/aws-cloudformation-templates/issues)
- Ask questions via [GitHub Discussions](https://github.com/method-security/aws-cloudformation-templates/discussions)
- Contact Method support at support@method.security

---

[unreleased]: https://github.com/method-security/aws-cloudformation-templates/compare/v1.0.0...HEAD
[0.1.0]: https://github.com/method-security/aws-cloudformation-templates/releases/tag/v1.0.0
