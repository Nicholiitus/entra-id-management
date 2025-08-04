# Microsoft 365 Copilot App Registration Setup Guide

This guide provides step-by-step instructions for setting up an Azure AD/Entra ID app registration that enables Microsoft Copilot for Microsoft 365 to read repositories securely.

## Prerequisites

Before starting, ensure you have:

### Required Software
- **PowerShell 7.0+** - For running deployment scripts
- **Azure PowerShell Module** - Latest version
- **Microsoft Graph PowerShell Module** - Latest version
- **Azure CLI** (optional) - For additional management tasks
- **Bicep CLI** (optional) - For template compilation

### Required Permissions
- **Azure AD/Entra ID Admin** - To create app registrations
- **Application Administrator** - To manage applications
- **Privileged Role Administrator** - To grant admin consent
- **Global Administrator** (for production deployments)

### Azure Resources
- **Azure Subscription** - With appropriate permissions
- **Azure AD/Entra ID Tenant** - Where the app will be registered
- **Resource Group** - For organizing resources

## Installation Steps

### Step 1: Install Required Modules

Open PowerShell as Administrator and run:

```powershell
# Install Azure PowerShell
Install-Module -Name Az -Repository PSGallery -Force -AllowClobber

# Install Microsoft Graph PowerShell
Install-Module -Name Microsoft.Graph -Repository PSGallery -Force -AllowClobber

# Install Bicep CLI (optional)
winget install Microsoft.Bicep
```

### Step 2: Authenticate to Azure

```powershell
# Connect to Azure
Connect-AzAccount

# Connect to Microsoft Graph
Connect-MgGraph -Scopes "Application.ReadWrite.All", "Directory.Read.All"

# Verify authentication
Get-AzContext
Get-MgContext
```

### Step 3: Prepare Environment

1. **Clone or download** this repository to your local machine
2. **Navigate** to the project directory
3. **Review parameters** in `bicep/parameters/` for your environment

### Step 4: Configure Parameters

Edit the parameters file for your target environment:

**For Production (`bicep/parameters/prod.parameters.json`):**
```json
{
  "parameters": {
    "appDisplayName": {
      "value": "Microsoft 365 Copilot Repository Reader"
    },
    "environment": {
      "value": "prod"
    },
    "enableAuditLogging": {
      "value": true
    }
  }
}
```

**For Development (`bicep/parameters/dev.parameters.json`):**
```json
{
  "parameters": {
    "appDisplayName": {
      "value": "Microsoft 365 Copilot Repository Reader - DEV"
    },
    "environment": {
      "value": "dev"
    },
    "enableAuditLogging": {
      "value": false
    }
  }
}
```

### Step 5: Deploy the App Registration

#### Option A: Using the PowerShell Script (Recommended)

```powershell
# For development environment
.\powershell\Deploy-AppRegistration.ps1 -Environment "dev"

# For production environment
.\powershell\Deploy-AppRegistration.ps1 -Environment "prod" -Force
```

#### Option B: Using Azure CLI and Bicep

```bash
# Create resource group
az group create --name "rg-m365copilot-prod" --location "East US 2"

# Deploy Bicep template
az deployment group create \
  --resource-group "rg-m365copilot-prod" \
  --template-file "bicep/app-registration.bicep" \
  --parameters "@bicep/parameters/prod.parameters.json"
```

### Step 6: Grant Admin Consent

After deployment, you must grant admin consent for the application permissions:

1. **Navigate** to [Azure AD Admin Center](https://aad.portal.azure.com)
2. **Go to** App registrations → Your app
3. **Click** API permissions
4. **Click** "Grant admin consent for [Your Organization]"
5. **Confirm** the consent

### Step 7: Validate Deployment

Run the validation script to ensure everything is configured correctly:

```powershell
# Get the App ID from deployment outputs
$appId = "your-app-id-here"

# Run validation
.\powershell\Test-AppRegistration.ps1 -AppId $appId -Environment "prod" -IncludePermissionTest -GenerateReport
```

### Step 8: Configure Microsoft 365 Copilot

1. **Access** Microsoft 365 Admin Center
2. **Navigate** to Copilot configuration
3. **Add** the app registration for repository access
4. **Configure** scopes and permissions as needed

## Post-Deployment Configuration

### Security Hardening

1. **Enable certificate authentication**:
   ```powershell
   .\scripts\generate-certificates.ps1 -AppId $appId
   ```

2. **Configure conditional access policies**
3. **Set up monitoring and alerting**
4. **Enable audit logging**

### Monitoring Setup

1. **Configure Log Analytics workspace**
2. **Set up Application Insights**
3. **Create monitoring dashboards**
4. **Configure alerting rules**

## Verification Checklist

- [ ] App registration created successfully
- [ ] Service principal exists
- [ ] Required permissions configured
- [ ] Admin consent granted
- [ ] Certificate authentication configured (if applicable)
- [ ] Audit logging enabled
- [ ] Monitoring configured
- [ ] Documentation updated
- [ ] Team notified

## Troubleshooting

### Common Issues

1. **Permission Denied Errors**
   - Ensure you have sufficient Azure AD permissions
   - Check if MFA is required and complete authentication

2. **Module Import Failures**
   - Update PowerShell modules to latest versions
   - Run PowerShell as Administrator

3. **Graph API Errors**
   - Verify Microsoft Graph authentication
   - Check required scopes are granted

### Getting Help

1. **Check the troubleshooting guide**: `docs/troubleshooting.md`
2. **Review error logs** in the PowerShell output
3. **Validate prerequisites** using `scripts/validate-setup.ps1`
4. **Contact your Azure Administrator** for permission issues

## Security Considerations

- **Use certificate authentication** in production environments
- **Enable audit logging** for compliance tracking
- **Regularly review** app permissions and access
- **Implement conditional access** policies
- **Monitor for suspicious activity**
- **Rotate credentials** regularly

## Next Steps

After successful deployment:

1. **Configure Microsoft 365 Copilot** to use the app registration
2. **Set up monitoring** and alerting
3. **Create backup procedures**
4. **Document the configuration** for your organization
5. **Train relevant staff** on management procedures

For more detailed information, refer to the other documentation files in this repository.
