# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Common Development Commands

### Linting and Validation

- `cfn-lint cloudformation/*.yaml` - Lint all CloudFormation templates using cfn-lint
- CloudFormation lint configuration is defined in `.cfnlintrc`

### Template Deployment

- Single account: `aws cloudformation create-stack --stack-name method-integration --template-body file://cloudformation/method-integration.yaml --parameters ParameterKey=MethodClientId,ParameterValue=YOUR_CLIENT_ID --capabilities CAPABILITY_NAMED_IAM`
- Organization-wide: Use StackSets or Terraform module as documented in respective READMEs

### Validation Commands

- `aws cloudformation validate-template --template-body file://cloudformation/[template-name].yaml` - Validate template syntax
- `aws cloudformation describe-stacks --stack-name method-integration --query 'Stacks[0].Outputs'` - Get stack outputs

## Architecture Overview

This repository contains deployment options for Method's AWS security integration:

### Repository Structure

- **cloudformation/** - CloudFormation templates for direct AWS deployment
  - `method-integration.yaml` - Single account deployment
  - `method-stackset-template.yaml` - Organization-wide StackSet deployment
- **terraform/** - Terraform modules for infrastructure-as-code deployment
  - `single-account/` - Terraform module for single account
  - `stackset/` - Terraform module for organization-wide deployment
- **examples/** - Working example configurations for both deployment methods

### Core Components

- **CloudFormation templates** include embedded Lambda functions for external ID generation
- **Terraform modules** wrap CloudFormation templates for IaC workflows
- Each deployment creates a unique external ID for secure cross-account access

### Security Model

- Cross-account role assumption from Method's AWS account (340350203523)
- Read-only access via AWS managed SecurityAudit policy
- Cryptographic external ID protection generated per deployment via Lambda
- OAuth2 authentication for Method platform API
- All access logged in CloudTrail

### Key Parameters

- `MethodClientId` - OAuth2 Client ID for Method platform (NoEcho parameter)
- `MethodClientSecret` - OAuth2 Client Secret for Method platform (NoEcho parameter)
- `MethodDomain` - Your Method platform domain (e.g., foo.method.delivery)
- `IAMRoleName` - Customizable role name (defaults to MethodIntegrationRole)
- `ProviderName` - Display name in Method platform (optional, auto-generated per account)

### Outputs

Each deployment provides:

- MethodIntegrationRoleArn - ARN of the IAM role created
- ExternalId - Unique external ID for cross-account access
- ProviderId - Method platform provider identifier
- ProviderName - Display name in Method platform
- AccountId - AWS account ID
- RoleName - Name of the IAM role

### Development Patterns

- Infrastructure as Code support via both CloudFormation and Terraform
- Embedded Lambda functions eliminate external dependencies
- Organization-wide deployment via StackSets
- OAuth2-based registration with Method platform
