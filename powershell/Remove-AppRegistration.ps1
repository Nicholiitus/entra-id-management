<#
.SYNOPSIS
    Safely removes Microsoft 365 Copilot app registration and associated resources

.DESCRIPTION
    This script provides a safe way to remove the app registration and all associated
    resources while following proper cleanup procedures and maintaining audit trails.

.PARAMETER AppId
    The Application (client) ID of the app registration to remove

.PARAMETER Environment
    The environment being cleaned up (dev, test, prod)

.PARAMETER RemoveServicePrincipal
    Also remove the associated service principal

.PARAMETER BackupBeforeRemoval
    Create a backup configuration before removal

.PARAMETER Force
    Skip confirmation prompts

.EXAMPLE
    .\Remove-AppRegistration.ps1 -AppId "12345678-1234-1234-1234-123456789012" -Environment "dev"

.EXAMPLE
    .\Remove-AppRegistration.ps1 -AppId "12345678-1234-1234-1234-123456789012" -BackupBeforeRemoval -Force

.NOTES
    Author: Center of Excellence Team
    Version: 1.0.0
    Requires: Microsoft Graph PowerShell module, appropriate permissions
    WARNING: This operation cannot be undone. Use with caution.
#>

[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory = $true)]
    [string]$AppId,
    
    [Parameter(Mandatory = $false)]
    [ValidateSet("dev", "test", "prod")]
    [string]$Environment = "dev",
    
    [Parameter(Mandatory = $false)]
    [switch]$RemoveServicePrincipal,
    
    [Parameter(Mandatory = $false)]
    [switch]$BackupBeforeRemoval,
    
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
    Write-Error "Failed to import required modules. Please ensure Microsoft Graph PowerShell modules are installed."
    exit 1
}

Write-Host "🗑️ Microsoft 365 Copilot App Registration Removal Tool" -ForegroundColor Red
Write-Host "App ID: $AppId" -ForegroundColor Cyan
Write-Host "Environment: $Environment" -ForegroundColor Cyan

# Safety checks for production
if ($Environment -eq "prod" -and -not $Force) {
    Write-Host "`n⚠️ WARNING: You are about to remove a PRODUCTION app registration!" -ForegroundColor Red
    Write-Host "This action cannot be undone and may impact live services." -ForegroundColor Red
    
    $confirmation = Read-Host "`nType 'DELETE-PROD-APP' to confirm removal"
    if ($confirmation -ne "DELETE-PROD-APP") {
        Write-Host "❌ Operation cancelled for safety" -ForegroundColor Yellow
        exit 0
    }
}

# Authenticate to Microsoft Graph
function Connect-ToGraph {
    Write-Host "`n🔐 Authenticating to Microsoft Graph..." -ForegroundColor Yellow
    
    try {
        $context = Get-MgContext
        if (-not $context) {
            Connect-MgGraph -Scopes "Application.ReadWrite.All", "Directory.AccessAsUser.All" -NoWelcome
        }
        
        Write-Host "✅ Successfully authenticated to Microsoft Graph" -ForegroundColor Green
    }
    catch {
        Write-Error "Failed to authenticate to Microsoft Graph: $_"
        exit 1
    }
}

# Backup app registration configuration
function Backup-AppRegistration {
    param($Application, $ServicePrincipal)
    
    if (-not $BackupBeforeRemoval) {
        return
    }
    
    Write-Host "`n💾 Creating backup..." -ForegroundColor Yellow
    
    try {
        $timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
        $backupPath = ".\backup-$AppId-$timestamp.json"
        
        $backup = @{
            Timestamp = Get-Date
            Environment = $Environment
            Application = $Application
            ServicePrincipal = $ServicePrincipal
            BackupReason = "Pre-removal backup"
        }
        
        $backup | ConvertTo-Json -Depth 10 | Out-File -FilePath $backupPath -Encoding UTF8
        
        Write-Host "✅ Backup created: $backupPath" -ForegroundColor Green
    }
    catch {
        Write-Warning "Failed to create backup: $_"
    }
}

# Remove service principal
function Remove-AppServicePrincipal {
    param($ServicePrincipal)
    
    if (-not $RemoveServicePrincipal -or -not $ServicePrincipal) {
        return
    }
    
    Write-Host "`n🔧 Removing service principal..." -ForegroundColor Yellow
    
    try {
        if ($PSCmdlet.ShouldProcess($ServicePrincipal.DisplayName, "Remove Service Principal")) {
            Remove-MgServicePrincipal -ServicePrincipalId $ServicePrincipal.Id -Confirm:$false
            Write-Host "✅ Service principal removed successfully" -ForegroundColor Green
        }
    }
    catch {
        Write-Warning "Failed to remove service principal: $_"
    }
}

# Remove app registration
function Remove-AppRegistration {
    param($Application)
    
    Write-Host "`n🗑️ Removing app registration..." -ForegroundColor Yellow
    
    try {
        if ($PSCmdlet.ShouldProcess($Application.DisplayName, "Remove App Registration")) {
            Remove-MgApplication -ApplicationId $Application.Id -Confirm:$false
            Write-Host "✅ App registration removed successfully" -ForegroundColor Green
        }
    }
    catch {
        Write-Error "Failed to remove app registration: $_"
        throw
    }
}

# Log removal action
function Write-RemovalLog {
    Write-Host "`n📝 Logging removal action..." -ForegroundColor Yellow
    
    try {
        $logEntry = @{
            Timestamp = Get-Date
            Action = "App Registration Removal"
            AppId = $AppId
            Environment = $Environment
            User = $env:USERNAME
            Computer = $env:COMPUTERNAME
        }
        
        $logPath = ".\removal-log.json"
        
        if (Test-Path $logPath) {
            $existingLog = Get-Content $logPath | ConvertFrom-Json
            $existingLog += $logEntry
        }
        else {
            $existingLog = @($logEntry)
        }
        
        $existingLog | ConvertTo-Json -Depth 5 | Out-File -FilePath $logPath -Encoding UTF8
        
        Write-Host "✅ Removal action logged" -ForegroundColor Green
    }
    catch {
        Write-Warning "Failed to log removal action: $_"
    }
}

# Main execution
try {
    Connect-ToGraph
    
    # Get app registration
    Write-Host "`n🔍 Finding app registration..." -ForegroundColor Yellow
    $application = Get-MgApplication -Filter "appId eq '$AppId'"
    
    if (-not $application) {
        Write-Host "❌ App registration not found with ID: $AppId" -ForegroundColor Red
        exit 1
    }
    
    Write-Host "✅ Found app registration: $($application.DisplayName)" -ForegroundColor Green
    
    # Get service principal if it exists
    $servicePrincipal = $null
    try {
        $servicePrincipal = Get-MgServicePrincipal -Filter "appId eq '$AppId'"
        if ($servicePrincipal) {
            Write-Host "✅ Found associated service principal" -ForegroundColor Green
        }
    }
    catch {
        Write-Host "ℹ️ No service principal found (this is normal)" -ForegroundColor Gray
    }
    
    # Final confirmation
    if (-not $Force) {
        Write-Host "`n⚠️ FINAL CONFIRMATION" -ForegroundColor Red
        Write-Host "App Name: $($application.DisplayName)" -ForegroundColor White
        Write-Host "App ID: $AppId" -ForegroundColor White
        Write-Host "Environment: $Environment" -ForegroundColor White
        
        $finalConfirm = Read-Host "`nAre you absolutely sure you want to remove this app registration? (yes/no)"
        if ($finalConfirm -ne "yes") {
            Write-Host "❌ Operation cancelled" -ForegroundColor Yellow
            exit 0
        }
    }
    
    # Create backup if requested
    Backup-AppRegistration -Application $application -ServicePrincipal $servicePrincipal
    
    # Remove resources
    Remove-AppServicePrincipal -ServicePrincipal $servicePrincipal
    Remove-AppRegistration -Application $application
    
    # Log the removal
    Write-RemovalLog
    
    Write-Host "`n✅ App registration removal completed successfully!" -ForegroundColor Green
    Write-Host "The app registration and associated resources have been removed." -ForegroundColor White
    
    if ($BackupBeforeRemoval) {
        Write-Host "A backup was created before removal for audit purposes." -ForegroundColor Cyan
    }
}
catch {
    Write-Error "❌ Removal failed: $_"
    exit 1
}
