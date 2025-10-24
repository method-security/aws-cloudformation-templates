# Contributing to Method AWS Integration Templates

Thank you for your interest in contributing to the Method AWS integration templates! We welcome contributions from the community.

## How to Contribute

### Reporting Issues

If you find a bug or have a feature request:

1. Check the [existing issues](https://github.com/method-security/aws-cloudformation-templates/issues) to avoid duplicates
2. If your issue is new, [create a new issue](https://github.com/method-security/aws-cloudformation-templates/issues/new)
3. Provide a clear description with:
   - Steps to reproduce (for bugs)
   - Expected vs actual behavior
   - Your environment details (AWS region, Terraform/CloudFormation version, etc.)
   - Relevant logs (redact any sensitive information)

### Submitting Changes

1. **Fork the repository**
   ```bash
   # Click "Fork" on GitHub, then clone your fork
   git clone https://github.com/YOUR_USERNAME/aws-cloudformation-templates.git
   cd aws-cloudformation-templates
   ```

2. **Create a feature branch**
   ```bash
   git checkout -b feature/your-feature-name
   ```

3. **Make your changes**
   - Follow the existing code style and conventions
   - Keep changes focused and atomic
   - Update documentation as needed

4. **Test your changes**
   - Lint CloudFormation templates: `cfn-lint cloudformation/*.yaml`
   - Validate Terraform: `terraform validate` in each module directory
   - Test deployments in a non-production environment

5. **Commit your changes**
   ```bash
   git add .
   git commit -m "Add feature: brief description"
   ```

   Follow these commit message guidelines:
   - Use present tense ("Add feature" not "Added feature")
   - Use imperative mood ("Fix bug" not "Fixes bug")
   - Keep first line under 72 characters
   - Add detailed explanation in the body if needed

6. **Push to your fork**
   ```bash
   git push origin feature/your-feature-name
   ```

7. **Open a Pull Request**
   - Go to the original repository on GitHub
   - Click "New Pull Request"
   - Select your fork and branch
   - Provide a clear description of your changes
   - Link any related issues

## Development Guidelines

### CloudFormation Templates

- **Lint before committing**: Run `cfn-lint cloudformation/*.yaml`
- **Follow AWS best practices**: Use AWS-managed policies where possible
- **Add comments**: Explain complex logic or non-obvious decisions
- **Parameter validation**: Use appropriate parameter constraints
- **Test thoroughly**: Deploy and test in a development account

### Terraform Modules

- **Format code**: Run `terraform fmt -recursive`
- **Validate**: Run `terraform validate` in each module
- **Variable descriptions**: Provide clear descriptions for all variables
- **Outputs**: Document what each output provides
- **Version constraints**: Specify appropriate version requirements

### Documentation

- **Update READMEs**: Keep documentation in sync with code changes
- **Add examples**: Include working examples for new features
- **Clear language**: Write for users with varying experience levels
- **Test instructions**: Verify all commands and examples work

### Code Style

- **YAML**: 2-space indentation, use comments liberally
- **Terraform**: Follow [Terraform style conventions](https://developer.hashicorp.com/terraform/language/syntax/style)
- **File endings**: Add newline at end of all files (for linting)
- **No trailing whitespace**: Remove whitespace at end of lines

## Development Workflow

### Setting Up Your Environment

```bash
# Install required tools
pip install cfn-lint
brew install terraform  # or your preferred method

# Clone and setup
git clone https://github.com/method-security/aws-cloudformation-templates.git
cd aws-cloudformation-templates
```

### Testing Your Changes

1. **Lint CloudFormation**
   ```bash
   cfn-lint cloudformation/*.yaml
   ```

2. **Validate Terraform**
   ```bash
   cd terraform/single-account
   terraform init
   terraform validate
   terraform fmt -check
   ```

3. **Test deployment** (optional but recommended)
   ```bash
   # In a development AWS account
   terraform plan
   # Review the plan carefully
   terraform apply
   # Test functionality
   terraform destroy
   ```

## Pull Request Review Process

1. **Automated checks**: CI/CD will run linting and validation
2. **Code review**: Maintainers will review your changes
3. **Feedback**: Address any requested changes
4. **Approval**: Once approved, maintainers will merge

## What We're Looking For

### Good Candidates for Contribution

- Bug fixes
- Documentation improvements
- New examples or use cases
- Support for additional AWS regions or partitions
- Performance improvements
- Enhanced error handling
- Additional output values

### Please Avoid

- Breaking changes without discussion
- Reducing IAM permissions (may break Method functionality)
- Adding external dependencies
- Overly complex solutions when simple ones exist

## Community Guidelines

- Be respectful and inclusive
- Follow our [Code of Conduct](CODE_OF_CONDUCT.md)
- Help others in issues and discussions
- Share knowledge and experience

## Getting Help

- **Questions**: Use [GitHub Discussions](https://github.com/method-security/aws-cloudformation-templates/discussions)
- **Bugs**: Open an [issue](https://github.com/method-security/aws-cloudformation-templates/issues)
- **Method platform**: Contact support@method.security

## Recognition

Contributors will be recognized in:
- Pull request acknowledgments
- Release notes (for significant contributions)
- Our community

## License

By contributing, you agree that your contributions will be licensed under the Apache License 2.0, the same license as this project.

---

**Thank you for contributing!** Your efforts help make this project better for everyone.
