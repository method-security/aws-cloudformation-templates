# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Common Development Commands

### Linting and Validation

- `cfn-lint -t *.yaml` - Lint all CloudFormation templates using cfn-lint
- CloudFormation lint configuration is defined in `.cfnlintrc`

### Template Deployment

- Single account: `aws cloudformation create-stack --stack-name method-integration --template-body file://method-integration.yaml --parameters ParameterKey=MethodApiKey,ParameterValue=YOUR_API_KEY --capabilities CAPABILITY_NAMED_IAM`
- Organization-wide: First upload templates to S3, then use StackSets as documented in DEPLOYMENT_GUIDE.md

### Validation Commands

- `aws cloudformation validate-template --template-body file://[template-name].yaml` - Validate template syntax
- `aws cloudformation describe-stacks --stack-name method-integration --query 'Stacks[0].Outputs'` - Get stack outputs

## Architecture Overview

This repository contains AWS CloudFormation templates for Method's cybersecurity platform integration following a modular nested stack architecture:

### Core Components

- **method-integration.yaml** - Main orchestration template for single account deployment
- **method-stackset-template.yaml** - StackSet template for organization-wide deployment
- **method-lambda-handler.yaml** - Shared Lambda function component for external ID generation
- **method-iam-role.yaml** - Shared IAM role component with SecurityAudit permissions

### Template Relationships

- Both main templates (`method-integration.yaml` and `method-stackset-template.yaml`) reference shared components as nested stacks
- Templates can reference local files (relative paths) or S3 URLs via conditional parameters
- Each deployment creates a unique 64-character external ID for secure cross-account access

### Security Model

- Cross-account role assumption from Method's AWS account (340350203523)
- Read-only access via AWS managed SecurityAudit policy
- Cryptographic external ID protection generated per deployment
- All access logged in CloudTrail

### Key Parameters

- `MethodApiKey` - API key for Method platform integration (NoEcho parameter)
- `IAMRoleName` - Customizable role name (defaults to MethodIntegrationRole)
- `MethodLambdaTemplateURL` / `MethodRoleTemplateURL` - Optional S3 URLs for shared templates

### Outputs

Each deployment provides Method with:

- MethodIntegrationRoleArn
- ExternalId
- AccountId
- RoleName

### Development Patterns

- Modular design using nested stacks for reusability
- DRY principle - shared components referenced by multiple templates
- Conditional logic for local vs S3 template references
- Enterprise-ready StackSet support for organization deployment
