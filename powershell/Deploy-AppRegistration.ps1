<#
.SYNOPSIS
    Deploys Microsoft 365 Copilot app registration to Azure AD/Entra ID

.DESCRIPTION
    This script deploys an Azure AD app registration that enables Microsoft 365 Copilot 
    to read repositories securely. It follows center of excellence practices and includes
    comprehensive validation and error handling.

.PARAMETER Environment
    The target environment (dev, test, prod)

.PARAMETER ResourceGroupName
    The Azure resource group name where resources will be deployed

.PARAMETER SubscriptionId
    The Azure subscription ID (optional, uses current context if not specified)

.PARAMETER CertificateThumbprint
    Certificate thumbprint for secure authentication (optional)

.PARAMETER ValidateOnly
    Only validate the template without deploying

.PARAMETER Force
    Skip confirmation prompts

.EXAMPLE
    .\Deploy-AppRegistration.ps1 -Environment "prod" -ResourceGroupName "rg-copilot-prod"

.EXAMPLE
    .\Deploy-AppRegistration.ps1 -Environment "dev" -ValidateOnly

.NOTES
    Author: Center of Excellence Team
    Version: 1.0.0
    Requires: Az PowerShell module, appropriate Azure AD permissions
#>

[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("dev", "test", "prod")]
    [string]$Environment,
    
    [Parameter(Mandatory = $false)]
    [string]$ResourceGroupName = "rg-m365copilot-$Environment",
    
    [Parameter(Mandatory = $false)]
    [string]$SubscriptionId,
    
    [Parameter(Mandatory = $false)]
    [string]$CertificateThumbprint,
    
    [Parameter(Mandatory = $false)]
    [switch]$ValidateOnly,
    
    [Parameter(Mandatory = $false)]
    [switch]$Force
)

# Error handling
$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

# Import required modules
try {
    Import-Module Az.Accounts -Force -ErrorAction Stop
    Import-Module Az.Resources -Force -ErrorAction Stop
    Import-Module Microsoft.Graph.Authentication -Force -ErrorAction Stop
    Import-Module Microsoft.Graph.Applications -Force -ErrorAction Stop
}
catch {
    Write-Error "Failed to import required modules. Please ensure Az PowerShell and Microsoft Graph modules are installed."
    exit 1
}

# Variables
$templatePath = Join-Path $PSScriptRoot "..\bicep\app-registration.bicep"
$parametersPath = Join-Path $PSScriptRoot "..\bicep\parameters\$Environment.parameters.json"
$deploymentName = "appregistration-$Environment-$(Get-Date -Format 'yyyyMMddHHmmss')"

Write-Host "🚀 Starting Microsoft 365 Copilot App Registration Deployment" -ForegroundColor Green
Write-Host "Environment: $Environment" -ForegroundColor Cyan
Write-Host "Deployment Name: $deploymentName" -ForegroundColor Cyan

# Validate prerequisites
function Test-Prerequisites {
    Write-Verbose "Validating prerequisites..."
    
    # Check if template files exist
    if (-not (Test-Path $templatePath)) {
        throw "Bicep template not found at: $templatePath"
    }
    
    if (-not (Test-Path $parametersPath)) {
        throw "Parameters file not found at: $parametersPath"
    }
    
    # Check Azure authentication
    try {
        $context = Get-AzContext
        if (-not $context) {
            throw "Not authenticated to Azure. Please run Connect-AzAccount."
        }
        Write-Host "✅ Authenticated to Azure as: $($context.Account.Id)" -ForegroundColor Green
    }
    catch {
        throw "Azure authentication check failed: $_"
    }
    
    # Check Microsoft Graph authentication
    try {
        $graphContext = Get-MgContext
        if (-not $graphContext) {
            Write-Warning "Not authenticated to Microsoft Graph. Attempting to connect..."
            Connect-MgGraph -Scopes "Application.ReadWrite.All", "Directory.Read.All" -NoWelcome
        }
        Write-Host "✅ Authenticated to Microsoft Graph" -ForegroundColor Green
    }
    catch {
        throw "Microsoft Graph authentication failed: $_"
    }
    
    Write-Host "✅ All prerequisites validated successfully" -ForegroundColor Green
}

# Set Azure context
function Set-AzureContext {
    if ($SubscriptionId) {
        Write-Verbose "Setting Azure subscription context to: $SubscriptionId"
        try {
            Set-AzContext -SubscriptionId $SubscriptionId | Out-Null
            Write-Host "✅ Azure subscription context set to: $SubscriptionId" -ForegroundColor Green
        }
        catch {
            throw "Failed to set Azure subscription context: $_"
        }
    }
    else {
        $currentContext = Get-AzContext
        Write-Host "✅ Using current Azure subscription: $($currentContext.Subscription.Id)" -ForegroundColor Green
    }
}

# Validate Bicep template
function Test-BicepTemplate {
    Write-Host "🔍 Validating Bicep template..." -ForegroundColor Yellow
    
    try {
        $validationResult = Test-AzResourceGroupDeployment `
            -ResourceGroupName $ResourceGroupName `
            -TemplateFile $templatePath `
            -TemplateParameterFile $parametersPath
        
        if ($validationResult) {
            Write-Error "Template validation failed:"
            $validationResult | ForEach-Object { Write-Error $_.Message }
            throw "Template validation failed"
        }
        
        Write-Host "✅ Bicep template validation successful" -ForegroundColor Green
    }
    catch {
        throw "Template validation failed: $_"
    }
}

# Deploy the app registration
function Deploy-AppRegistration {
    if ($ValidateOnly) {
        Write-Host "✅ Validation completed successfully. Skipping deployment (ValidateOnly flag set)." -ForegroundColor Green
        return
    }
    
    if (-not $Force) {
        $confirmation = Read-Host "Are you sure you want to deploy to $Environment environment? (y/N)"
        if ($confirmation -ne 'y' -and $confirmation -ne 'Y') {
            Write-Host "❌ Deployment cancelled by user" -ForegroundColor Yellow
            return
        }
    }
    
    Write-Host "🚀 Starting deployment..." -ForegroundColor Yellow
    
    try {
        $deployment = New-AzResourceGroupDeployment `
            -Name $deploymentName `
            -ResourceGroupName $ResourceGroupName `
            -TemplateFile $templatePath `
            -TemplateParameterFile $parametersPath `
            -Verbose
        
        if ($deployment.ProvisioningState -eq "Succeeded") {
            Write-Host "✅ Deployment completed successfully!" -ForegroundColor Green
            
            # Display important outputs
            Write-Host "`n📋 Deployment Outputs:" -ForegroundColor Cyan
            $deployment.Outputs.Keys | ForEach-Object {
                Write-Host "  $($_): $($deployment.Outputs[$_].Value)" -ForegroundColor White
            }
            
            # Security reminder
            Write-Host "`n🔒 Security Reminder:" -ForegroundColor Yellow
            Write-Host "  - Admin consent is required for the application permissions" -ForegroundColor White
            Write-Host "  - Review and approve the permissions in Azure AD admin center" -ForegroundColor White
            Write-Host "  - Enable audit logging for compliance tracking" -ForegroundColor White
        }
        else {
            throw "Deployment failed with state: $($deployment.ProvisioningState)"
        }
    }
    catch {
        Write-Error "Deployment failed: $_"
        throw
    }
}

# Main execution
try {
    Test-Prerequisites
    Set-AzureContext
    
    # Ensure resource group exists
    $rg = Get-AzResourceGroup -Name $ResourceGroupName -ErrorAction SilentlyContinue
    if (-not $rg) {
        Write-Host "📁 Creating resource group: $ResourceGroupName" -ForegroundColor Yellow
        $rg = New-AzResourceGroup -Name $ResourceGroupName -Location "East US 2"
        Write-Host "✅ Resource group created successfully" -ForegroundColor Green
    }
    
    Test-BicepTemplate
    Deploy-AppRegistration
    
    Write-Host "`n🎉 App registration deployment process completed successfully!" -ForegroundColor Green
}
catch {
    Write-Error "❌ Deployment failed: $_"
    exit 1
}
