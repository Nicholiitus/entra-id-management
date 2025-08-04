<#
.SYNOPSIS
    Direct PowerShell deployment of Microsoft 365 Copilot app registration

.DESCRIPTION
    This script creates the app registration directly using Microsoft Graph PowerShell,
    bypassing the need for ARM/Bicep templates since app registrations are managed 
    through Microsoft Graph API, not Azure Resource Manager.

.PARAMETER Environment
    The target environment (dev, test, prod)

.PARAMETER Force
    Skip confirmation prompts

.EXAMPLE
    .\Deploy-AppRegistration-Direct.ps1 -Environment "dev"

.NOTES
    Author: Center of Excellence Team
    Version: 1.0.0
    Requires: Microsoft Graph PowerShell module with appropriate permissions
#>

[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("dev", "test", "prod")]
    [string]$Environment,
    
    [Parameter(Mandatory = $false)]
    [switch]$Force
)

# Error handling
$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

# Import required modules
try {
    Import-Module Microsoft.Graph.Authentication -Force -ErrorAction Stop
    Import-Module Microsoft.Graph.Applications -Force -ErrorAction Stop
}
catch {
    Write-Error "Failed to import required modules. Please ensure Microsoft Graph modules are installed."
    exit 1
}

# Variables from parameters file
$parametersPath = Join-Path $PSScriptRoot "..\bicep\parameters\$Environment.parameters.json"
$parameters = Get-Content $parametersPath | ConvertFrom-Json

$appDisplayName = $parameters.parameters.appDisplayName.value
$appDescription = $parameters.parameters.appDescription.value
$tags = $parameters.parameters.tags.value
$enableAuditLogging = $parameters.parameters.enableAuditLogging.value

Write-Host "🚀 Starting Microsoft 365 Copilot App Registration Deployment (Direct)" -ForegroundColor Green
Write-Host "Environment: $Environment" -ForegroundColor Cyan
Write-Host "App Name: $appDisplayName" -ForegroundColor Cyan

# Check authentication
function Test-GraphAuthentication {
    try {
        $context = Get-MgContext
        if (-not $context) {
            throw "Not authenticated to Microsoft Graph"
        }
        Write-Host "✅ Authenticated to Microsoft Graph as: $($context.Account)" -ForegroundColor Green
        return $true
    }
    catch {
        Write-Error "Microsoft Graph authentication required. Please run: Connect-MgGraph -Scopes 'Application.ReadWrite.All'"
        return $false
    }
}

# Create the app registration
function New-CopilotAppRegistration {
    Write-Host "`n🔧 Creating app registration..." -ForegroundColor Yellow
    
    try {
        # Check if app already exists
        $existingApp = Get-MgApplication -Filter "displayName eq '$appDisplayName'" -ErrorAction SilentlyContinue
        if ($existingApp) {
            if (-not $Force) {
                $confirm = Read-Host "App registration '$appDisplayName' already exists. Update it? (y/N)"
                if ($confirm -ne 'y' -and $confirm -ne 'Y') {
                    Write-Host "❌ Operation cancelled" -ForegroundColor Yellow
                    return $existingApp
                }
            }
            
            Write-Host "📝 Updating existing app registration..." -ForegroundColor Yellow
            return Update-ExistingApp -Application $existingApp
        }
        
        # Microsoft Graph API Application ID
        $microsoftGraphAppId = "00000003-0000-0000-c000-000000000000"
        
        # Required API permissions
        $requiredResourceAccess = @{
            ResourceAppId = $microsoftGraphAppId
            ResourceAccess = @(
                @{
                    Id = "06a5fe6d-c49d-46a7-b082-56b1b14103c7"  # Repository.Read.All
                    Type = "Role"  # Application permission
                },
                @{
                    Id = "e1fe6dd8-ba31-4d61-89e7-88639da4683d"  # User.Read
                    Type = "Scope"  # Delegated permission
                }
            )
        }
        
        # Create app registration
        $appParams = @{
            DisplayName = $appDisplayName
            Description = $appDescription
            SignInAudience = "AzureADMyOrg"
            RequiredResourceAccess = @($requiredResourceAccess)
            Tags = @("CenterOfExcellence", "Microsoft365Copilot", "RepositoryAccess", $Environment)
            Api = @{
                RequestedAccessTokenVersion = 2
            }
        }
        
        $app = New-MgApplication @appParams
        
        Write-Host "✅ App registration created successfully!" -ForegroundColor Green
        Write-Host "   App ID: $($app.AppId)" -ForegroundColor White
        Write-Host "   Object ID: $($app.Id)" -ForegroundColor White
        Write-Host "   Display Name: $($app.DisplayName)" -ForegroundColor White
        
        return $app
    }
    catch {
        Write-Error "Failed to create app registration: $_"
        throw
    }
}

# Update existing app registration
function Update-ExistingApp {
    param($Application)
    
    try {
        $microsoftGraphAppId = "00000003-0000-0000-c000-000000000000"
        
        $requiredResourceAccess = @{
            ResourceAppId = $microsoftGraphAppId
            ResourceAccess = @(
                @{
                    Id = "06a5fe6d-c49d-46a7-b082-56b1b14103c7"  # Repository.Read.All
                    Type = "Role"
                },
                @{
                    Id = "e1fe6dd8-ba31-4d61-89e7-88639da4683d"  # User.Read
                    Type = "Scope"
                }
            )
        }
        
        $updateParams = @{
            Description = $appDescription
            RequiredResourceAccess = @($requiredResourceAccess)
            Tags = @("CenterOfExcellence", "Microsoft365Copilot", "RepositoryAccess", $Environment)
        }
        
        Update-MgApplication -ApplicationId $Application.Id @updateParams
        
        $updatedApp = Get-MgApplication -ApplicationId $Application.Id
        Write-Host "✅ App registration updated successfully!" -ForegroundColor Green
        
        return $updatedApp
    }
    catch {
        Write-Error "Failed to update app registration: $_"
        throw
    }
}

# Create service principal
function New-CopilotServicePrincipal {
    param($Application)
    
    Write-Host "`n🔧 Creating service principal..." -ForegroundColor Yellow
    
    try {
        # Check if service principal already exists
        $existingSP = Get-MgServicePrincipal -Filter "appId eq '$($Application.AppId)'" -ErrorAction SilentlyContinue
        if ($existingSP) {
            Write-Host "✅ Service principal already exists" -ForegroundColor Green
            return $existingSP
        }
        
        $spParams = @{
            AppId = $Application.AppId
            DisplayName = $Application.DisplayName
            Tags = @("CenterOfExcellence", "Microsoft365Copilot", $Environment)
        }
        
        $servicePrincipal = New-MgServicePrincipal @spParams
        
        Write-Host "✅ Service principal created successfully!" -ForegroundColor Green
        Write-Host "   Service Principal ID: $($servicePrincipal.Id)" -ForegroundColor White
        
        return $servicePrincipal
    }
    catch {
        Write-Error "Failed to create service principal: $_"
        throw
    }
}

# Display next steps
function Show-NextSteps {
    param($Application, $ServicePrincipal)
    
    Write-Host "`n🎯 Deployment Summary:" -ForegroundColor Cyan
    Write-Host "   App Registration ID: $($Application.Id)" -ForegroundColor White
    Write-Host "   Application (Client) ID: $($Application.AppId)" -ForegroundColor White
    Write-Host "   Service Principal ID: $($ServicePrincipal.Id)" -ForegroundColor White
    Write-Host "   Environment: $Environment" -ForegroundColor White
    
    Write-Host "`n📋 Required Next Steps:" -ForegroundColor Yellow
    Write-Host "1. 🔐 Grant Admin Consent:" -ForegroundColor Red
    Write-Host "   - Go to Azure AD Admin Center: https://aad.portal.azure.com" -ForegroundColor White
    Write-Host "   - Navigate to App registrations → $($Application.DisplayName)" -ForegroundColor White
    Write-Host "   - Click 'API permissions' → 'Grant admin consent'" -ForegroundColor White
    
    Write-Host "`n2. ✅ Test the Deployment:" -ForegroundColor Red
    Write-Host "   .\powershell\Test-AppRegistration.ps1 -AppId '$($Application.AppId)' -Environment '$Environment' -IncludePermissionTest" -ForegroundColor Cyan
    
    Write-Host "`n3. 🔐 Generate Certificates (Recommended):" -ForegroundColor Red
    Write-Host "   .\scripts\generate-certificates.ps1 -AppId '$($Application.AppId)' -Environment '$Environment'" -ForegroundColor Cyan
    
    Write-Host "`n4. 🔧 Configure Microsoft 365 Copilot:" -ForegroundColor Red
    Write-Host "   - Add this app registration to Microsoft 365 Copilot configuration" -ForegroundColor White
    Write-Host "   - Configure repository access scopes as needed" -ForegroundColor White
    
    Write-Host "`n🎉 Deployment completed successfully!" -ForegroundColor Green
}

# Main execution
try {
    if (-not (Test-GraphAuthentication)) {
        exit 1
    }
    
    # Create app registration
    $application = New-CopilotAppRegistration
    
    # Create service principal
    $servicePrincipal = New-CopilotServicePrincipal -Application $application
    
    # Display next steps
    Show-NextSteps -Application $application -ServicePrincipal $servicePrincipal
    
    # Export deployment information
    $deploymentInfo = @{
        Timestamp = Get-Date
        Environment = $Environment
        Application = @{
            Id = $application.Id
            AppId = $application.AppId
            DisplayName = $application.DisplayName
        }
        ServicePrincipal = @{
            Id = $servicePrincipal.Id
            DisplayName = $servicePrincipal.DisplayName
        }
        NextSteps = @(
            "Grant admin consent in Azure AD portal",
            "Test deployment with Test-AppRegistration.ps1",
            "Generate certificates for production use",
            "Configure Microsoft 365 Copilot"
        )
    }
    
    $deploymentPath = ".\deployment-info-$Environment-$(Get-Date -Format 'yyyyMMddHHmmss').json"
    $deploymentInfo | ConvertTo-Json -Depth 5 | Out-File -FilePath $deploymentPath -Encoding UTF8
    Write-Host "`n💾 Deployment information saved to: $deploymentPath" -ForegroundColor Cyan
}
catch {
    Write-Error "❌ Deployment failed: $_"
    exit 1
}
