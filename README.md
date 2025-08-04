# Entra ID Management Repository

This workspace contains everything needed to create and manage Azure AD/Entra ID app registrations, identity governance, and security configurations following Microsoft's Center of Excellence practices.

## Overview

This solution provides comprehensive Entra ID management capabilities including:

- **App Registration Management**: Microsoft 365 Copilot and other application registrations
- **Security & Compliance**: Certificate-based authentication and governance policies  
- **Automated Deployment**: PowerShell scripts and Infrastructure as Code templates
- **Identity Governance**: Best practices for access management and monitoring

## Current Projects

### Microsoft 365 Copilot Repository Reader
- **Status**: ✅ Successfully deployed to DEV environment
- **App ID**: `58913e62-3a96-48db-bac8-64f000e98329`
- **Purpose**: Enable Microsoft Copilot for Microsoft 365 to read repositories securely

## Project Structure

```
├── bicep/                          # Infrastructure as Code templates
│   ├── app-registration.bicep      # Main app registration template
│   ├── permissions.bicep           # API permissions configuration
│   └── parameters/                 # Environment-specific parameters
├── powershell/                     # PowerShell automation scripts
│   ├── modules/                    # Reusable PowerShell modules
│   ├── Deploy-AppRegistration.ps1  # Main deployment script
│   ├── Test-AppRegistration.ps1    # Validation script
│   └── Remove-AppRegistration.ps1  # Cleanup script
├── docs/                           # Documentation
│   ├── setup-guide.md             # Step-by-step setup guide
│   ├── security-considerations.md  # Security best practices
│   └── troubleshooting.md          # Common issues and solutions
├── governance/                     # Governance and compliance
│   ├── security-policy.md          # Security policies
│   └── compliance-checklist.md     # Compliance requirements
└── scripts/                        # Utility scripts
    ├── validate-setup.ps1          # Environment validation
    └── generate-certificates.ps1   # Certificate generation
```

## Quick Start

1. **Prerequisites Setup**
   ```powershell
   .\scripts\validate-setup.ps1
   ```

2. **Deploy App Registration**
   ```powershell
   .\powershell\Deploy-AppRegistration.ps1 -Environment "Production"
   ```

3. **Validate Deployment**
   ```powershell
   .\powershell\Test-AppRegistration.ps1
   ```

## Features

- ✅ Secure app registration with minimal required permissions
- ✅ Repository read access for Microsoft 365 Copilot
- ✅ Automated deployment with PowerShell and Bicep
- ✅ Center of Excellence compliance
- ✅ Security best practices implementation
- ✅ Comprehensive documentation and troubleshooting

## Security Features

- Certificate-based authentication
- Principle of least privilege
- Audit logging enabled
- Conditional access compliance
- Multi-factor authentication support

## Requirements

- Azure PowerShell Module 10.0+
- Azure CLI 2.50+
- Appropriate Azure AD permissions
- Microsoft 365 Copilot license

## Support

For issues and questions, refer to the troubleshooting guide in `docs/troubleshooting.md`.
