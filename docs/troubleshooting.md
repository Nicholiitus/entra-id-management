# Troubleshooting Guide

This guide helps resolve common issues encountered when deploying and managing the Microsoft 365 Copilot app registration.

## Common Issues and Solutions

### Authentication Issues

#### Issue: "Connect-AzAccount fails"
**Symptoms:**
- Authentication timeouts
- Browser login loops
- MFA challenges not appearing

**Solutions:**
1. **Clear authentication cache:**
   ```powershell
   Clear-AzContext -Force
   Disconnect-AzAccount -Force
   Connect-AzAccount
   ```

2. **Use device code authentication:**
   ```powershell
   Connect-AzAccount -UseDeviceAuthentication
   ```

3. **Check proxy settings:**
   ```powershell
   # Set proxy if required
   [System.Net.WebRequest]::DefaultWebProxy.Credentials = [System.Net.CredentialCache]::DefaultCredentials
   ```

#### Issue: "Microsoft Graph authentication fails"
**Symptoms:**
- Insufficient privileges errors
- Scope not granted errors
- Token validation failures

**Solutions:**
1. **Connect with correct scopes:**
   ```powershell
   Disconnect-MgGraph
   Connect-MgGraph -Scopes "Application.ReadWrite.All", "Directory.Read.All", "Directory.AccessAsUser.All"
   ```

2. **Verify permissions in Azure AD:**
   - Go to Azure AD → Enterprise applications
   - Find Microsoft Graph Command Line Tools
   - Check granted permissions

3. **Request admin consent:**
   ```powershell
   Connect-MgGraph -Scopes "Application.ReadWrite.All" -ConsentUI
   ```

### Permission Issues

#### Issue: "Insufficient privileges to complete the operation"
**Symptoms:**
- Cannot create app registrations
- Cannot grant permissions
- Access denied errors

**Solutions:**
1. **Verify required roles:**
   - Application Administrator
   - Cloud Application Administrator
   - Global Administrator (for admin consent)

2. **Check user permissions:**
   ```powershell
   Get-MgContext | Select-Object Account, Scopes, TenantId
   ```

3. **Request role assignment:**
   - Contact Azure AD administrator
   - Request minimum required roles
   - Use Privileged Identity Management if available

#### Issue: "Admin consent required"
**Symptoms:**
- Permissions show as "Not granted"
- API calls fail with consent errors
- Application cannot access resources

**Solutions:**
1. **Grant admin consent via portal:**
   - Azure AD → App registrations → Your app
   - API permissions → Grant admin consent

2. **Use PowerShell to grant consent:**
   ```powershell
   # Get service principal
   $sp = Get-MgServicePrincipal -Filter "appId eq 'your-app-id'"
   
   # Grant admin consent (requires Global Admin)
   New-MgOauth2PermissionGrant -ClientId $sp.Id -ConsentType "AllPrincipals" -ResourceId "graph-service-principal-id" -Scope "Repository.Read.All User.Read"
   ```

### Deployment Issues

#### Issue: "Bicep template validation fails"
**Symptoms:**
- Template syntax errors
- Parameter validation failures
- Resource type not found

**Solutions:**
1. **Validate Bicep syntax:**
   ```bash
   bicep build bicep/app-registration.bicep
   ```

2. **Check parameter files:**
   ```powershell
   Test-Json (Get-Content bicep/parameters/prod.parameters.json)
   ```

3. **Update Bicep CLI:**
   ```bash
   az bicep upgrade
   ```

#### Issue: "Resource group deployment fails"
**Symptoms:**
- Deployment state shows failed
- Resource creation errors
- Timeout errors

**Solutions:**
1. **Check deployment logs:**
   ```powershell
   Get-AzResourceGroupDeployment -ResourceGroupName "your-rg" | Select-Object DeploymentName, ProvisioningState
   ```

2. **Review error details:**
   ```powershell
   Get-AzResourceGroupDeploymentOperation -ResourceGroupName "your-rg" -DeploymentName "your-deployment"
   ```

3. **Clean up failed deployment:**
   ```powershell
   Remove-AzResourceGroupDeployment -ResourceGroupName "your-rg" -Name "failed-deployment"
   ```

### Module and Dependency Issues

#### Issue: "Module not found or import fails"
**Symptoms:**
- Import-Module errors
- Module version conflicts
- Command not recognized

**Solutions:**
1. **Install required modules:**
   ```powershell
   Install-Module Az -Repository PSGallery -Force -AllowClobber
   Install-Module Microsoft.Graph -Repository PSGallery -Force -AllowClobber
   ```

2. **Update modules:**
   ```powershell
   Update-Module Az
   Update-Module Microsoft.Graph
   ```

3. **Resolve version conflicts:**
   ```powershell
   # Uninstall all versions
   Get-Module Az -ListAvailable | Uninstall-Module -Force
   
   # Install latest version
   Install-Module Az -Repository PSGallery -Force
   ```

#### Issue: "PowerShell execution policy prevents script execution"
**Symptoms:**
- Scripts cannot be executed
- Security warnings
- Execution policy errors

**Solutions:**
1. **Set execution policy:**
   ```powershell
   Set-ExecutionPolicy RemoteSigned -Scope CurrentUser
   ```

2. **Bypass for single session:**
   ```powershell
   powershell.exe -ExecutionPolicy Bypass -File "script.ps1"
   ```

3. **Use VS Code integrated terminal:**
   - Terminal → New Terminal
   - Run scripts directly in VS Code

### Certificate Issues

#### Issue: "Certificate generation fails"
**Symptoms:**
- New-SelfSignedCertificate errors
- Certificate store access denied
- Invalid certificate errors

**Solutions:**
1. **Run PowerShell as Administrator:**
   - Right-click PowerShell
   - Select "Run as Administrator"

2. **Check certificate store permissions:**
   ```powershell
   # List certificate stores
   Get-ChildItem Cert:\CurrentUser\
   ```

3. **Use different certificate store:**
   ```powershell
   # Use LocalMachine store (requires admin)
   New-SelfSignedCertificate -CertStoreLocation "Cert:\LocalMachine\My"
   ```

#### Issue: "Certificate upload to Azure AD fails"
**Symptoms:**
- Certificate not accepted
- Format errors
- Invalid certificate errors

**Solutions:**
1. **Verify certificate format:**
   - Use .cer format for upload
   - Ensure certificate is valid
   - Check expiration date

2. **Re-export certificate:**
   ```powershell
   $cert = Get-Item "Cert:\CurrentUser\My\thumbprint"
   Export-Certificate -Cert $cert -FilePath "certificate.cer" -Type CERT
   ```

### Network and Connectivity Issues

#### Issue: "Cannot reach Azure endpoints"
**Symptoms:**
- Network timeouts
- Connection refused errors
- DNS resolution failures

**Solutions:**
1. **Test connectivity:**
   ```powershell
   Test-NetConnection management.azure.com -Port 443
   Test-NetConnection graph.microsoft.com -Port 443
   ```

2. **Configure proxy settings:**
   ```powershell
   # Set proxy for PowerShell
   $proxy = New-Object System.Net.WebProxy("http://proxy:8080")
   [System.Net.WebRequest]::DefaultWebProxy = $proxy
   ```

3. **Check firewall rules:**
   - Allow outbound HTTPS (443)
   - Allow Azure service tags
   - Configure corporate firewall

### Microsoft 365 Copilot Integration Issues

#### Issue: "Copilot cannot access repositories"
**Symptoms:**
- Repository content not available in Copilot
- Permission denied in Copilot
- Authentication failures

**Solutions:**
1. **Verify app registration configuration:**
   ```powershell
   .\powershell\Test-AppRegistration.ps1 -AppId "your-app-id" -IncludePermissionTest
   ```

2. **Check repository access permissions:**
   - Verify Repository.Read.All is granted
   - Ensure admin consent is provided
   - Check repository-specific permissions

3. **Test API access:**
   ```powershell
   # Test Graph API access
   Invoke-MgGraphRequest -Uri "https://graph.microsoft.com/v1.0/me/repositories"
   ```

## Diagnostic Commands

### Environment Validation
```powershell
# Run comprehensive environment check
.\scripts\validate-setup.ps1 -GenerateReport

# Check PowerShell version
$PSVersionTable

# Check module versions
Get-Module Az -ListAvailable | Select-Object Name, Version
Get-Module Microsoft.Graph -ListAvailable | Select-Object Name, Version
```

### Authentication Status
```powershell
# Check Azure authentication
Get-AzContext | Select-Object Account, Subscription, Tenant

# Check Graph authentication
Get-MgContext | Select-Object Account, Scopes, TenantId

# Test permissions
Get-MgApplication -Top 1
```

### App Registration Diagnostics
```powershell
# Get app registration details
$app = Get-MgApplication -Filter "displayName eq 'Microsoft 365 Copilot Repository Reader'"
$app | Select-Object Id, AppId, DisplayName, SignInAudience

# Check permissions
$app.RequiredResourceAccess | ConvertTo-Json -Depth 5

# Verify service principal
Get-MgServicePrincipal -Filter "appId eq '$($app.AppId)'"
```

## Getting Additional Help

### Microsoft Documentation
- [Azure AD App Registration Guide](https://docs.microsoft.com/azure/active-directory/develop/quickstart-register-app)
- [Microsoft Graph PowerShell SDK](https://docs.microsoft.com/graph/powershell/get-started)
- [Azure PowerShell Documentation](https://docs.microsoft.com/powershell/azure/)

### Support Channels
1. **Azure Support Portal** - For Azure-related issues
2. **Microsoft 365 Admin Center** - For Copilot-specific issues
3. **Stack Overflow** - Community support with tags: azure-active-directory, microsoft-graph
4. **GitHub Issues** - For PowerShell module issues

### Log Locations
- **Azure Activity Logs** - Azure portal → Monitor → Activity log
- **Azure AD Audit Logs** - Azure AD → Monitoring → Audit logs
- **PowerShell Transcripts** - Enable with `Start-Transcript`

### Contact Information
For enterprise support or escalations:
- IT Security Team: security@company.com
- Azure Administrators: azure-admins@company.com
- Microsoft 365 Team: m365-support@company.com

Remember to include relevant error messages, log excerpts, and environment details when requesting support.
