<#
.SYNOPSIS
    Validates the environment setup for Microsoft 365 Copilot app registration deployment

.DESCRIPTION
    This script checks all prerequisites required for deploying the Microsoft 365 Copilot
    app registration solution, including software installations, permissions, and connectivity.

.PARAMETER SkipConnectivityTests
    Skip network connectivity and API tests

.PARAMETER GenerateReport
    Generate a detailed validation report

.EXAMPLE
    .\validate-setup.ps1

.EXAMPLE
    .\validate-setup.ps1 -SkipConnectivityTests -GenerateReport

.NOTES
    Author: Center of Excellence Team
    Version: 1.0.0
    Run this script before attempting deployment
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [switch]$SkipConnectivityTests,
    
    [Parameter(Mandatory = $false)]
    [switch]$GenerateReport
)

# Error handling
$ErrorActionPreference = "Continue"
Set-StrictMode -Version Latest

# Validation results collection
$validationResults = @()
$startTime = Get-Date

Write-Host "🔍 Microsoft 365 Copilot App Registration - Environment Validation" -ForegroundColor Green
Write-Host "Start Time: $($startTime.ToString('yyyy-MM-dd HH:mm:ss'))" -ForegroundColor Cyan

# Helper function to add validation results
function Add-ValidationResult {
    param(
        [string]$Category,
        [string]$Check,
        [string]$Status,
        [string]$Details,
        [string]$Recommendation = ""
    )
    
    $result = [PSCustomObject]@{
        Category = $Category
        Check = $Check
        Status = $Status
        Details = $Details
        Recommendation = $Recommendation
        Timestamp = Get-Date
    }
    
    $script:validationResults += $result
    
    $color = switch ($Status) {
        "PASS" { "Green" }
        "FAIL" { "Red" }
        "WARN" { "Yellow" }
        default { "White" }
    }
    
    Write-Host "  [$Status] $Check" -ForegroundColor $color
    if ($Details) {
        Write-Host "      $Details" -ForegroundColor Gray
    }
    if ($Recommendation) {
        Write-Host "      💡 $Recommendation" -ForegroundColor Cyan
    }
}

# Test PowerShell version
function Test-PowerShellVersion {
    Write-Host "`n🔧 Checking PowerShell Environment..." -ForegroundColor Yellow
    
    $psVersion = $PSVersionTable.PSVersion
    
    if ($psVersion.Major -ge 7) {
        Add-ValidationResult -Category "Environment" -Check "PowerShell Version" -Status "PASS" -Details "PowerShell $psVersion"
    }
    elseif ($psVersion.Major -eq 5 -and $psVersion.Minor -ge 1) {
        Add-ValidationResult -Category "Environment" -Check "PowerShell Version" -Status "WARN" -Details "PowerShell $psVersion (consider upgrading)" -Recommendation "Upgrade to PowerShell 7+ for better performance and features"
    }
    else {
        Add-ValidationResult -Category "Environment" -Check "PowerShell Version" -Status "FAIL" -Details "PowerShell $psVersion (too old)" -Recommendation "Upgrade to PowerShell 7+ or at least 5.1"
    }
}

# Test required modules
function Test-RequiredModules {
    Write-Host "`n📦 Checking Required Modules..." -ForegroundColor Yellow
    
    $requiredModules = @(
        @{ Name = "Az.Accounts"; MinVersion = "2.12.0" },
        @{ Name = "Az.Resources"; MinVersion = "6.0.0" },
        @{ Name = "Microsoft.Graph.Authentication"; MinVersion = "1.19.0" },
        @{ Name = "Microsoft.Graph.Applications"; MinVersion = "1.19.0" }
    )
    
    foreach ($module in $requiredModules) {
        try {
            $installedModule = Get-Module -Name $module.Name -ListAvailable | Sort-Object Version -Descending | Select-Object -First 1
            
            if ($installedModule) {
                if ($installedModule.Version -ge [Version]$module.MinVersion) {
                    Add-ValidationResult -Category "Modules" -Check $module.Name -Status "PASS" -Details "Version $($installedModule.Version)"
                }
                else {
                    Add-ValidationResult -Category "Modules" -Check $module.Name -Status "WARN" -Details "Version $($installedModule.Version) (outdated)" -Recommendation "Update to version $($module.MinVersion) or later"
                }
            }
            else {
                Add-ValidationResult -Category "Modules" -Check $module.Name -Status "FAIL" -Details "Module not installed" -Recommendation "Install-Module -Name $($module.Name) -Repository PSGallery -Force"
            }
        }
        catch {
            Add-ValidationResult -Category "Modules" -Check $module.Name -Status "FAIL" -Details "Error checking module: $_"
        }
    }
}

# Test execution policy
function Test-ExecutionPolicy {
    Write-Host "`n🔒 Checking Execution Policy..." -ForegroundColor Yellow
    
    $executionPolicy = Get-ExecutionPolicy
    $allowedPolicies = @("RemoteSigned", "Unrestricted", "Bypass")
    
    if ($executionPolicy -in $allowedPolicies) {
        Add-ValidationResult -Category "Security" -Check "Execution Policy" -Status "PASS" -Details "Policy: $executionPolicy"
    }
    else {
        Add-ValidationResult -Category "Security" -Check "Execution Policy" -Status "FAIL" -Details "Policy: $executionPolicy (too restrictive)" -Recommendation "Set-ExecutionPolicy RemoteSigned -Scope CurrentUser"
    }
}

# Test Azure connectivity
function Test-AzureConnectivity {
    if ($SkipConnectivityTests) {
        return
    }
    
    Write-Host "`n☁️ Testing Azure Connectivity..." -ForegroundColor Yellow
    
    try {
        $context = Get-AzContext -ErrorAction SilentlyContinue
        
        if ($context) {
            Add-ValidationResult -Category "Connectivity" -Check "Azure Authentication" -Status "PASS" -Details "Authenticated as $($context.Account.Id)"
            
            # Test subscription access
            try {
                $subscription = Get-AzSubscription -SubscriptionId $context.Subscription.Id -ErrorAction Stop
                Add-ValidationResult -Category "Connectivity" -Check "Azure Subscription Access" -Status "PASS" -Details "Subscription: $($subscription.Name)"
            }
            catch {
                Add-ValidationResult -Category "Connectivity" -Check "Azure Subscription Access" -Status "FAIL" -Details "Cannot access subscription: $_"
            }
        }
        else {
            Add-ValidationResult -Category "Connectivity" -Check "Azure Authentication" -Status "WARN" -Details "Not authenticated to Azure" -Recommendation "Run Connect-AzAccount to authenticate"
        }
    }
    catch {
        Add-ValidationResult -Category "Connectivity" -Check "Azure Authentication" -Status "FAIL" -Details "Error checking Azure authentication: $_"
    }
}

# Test Microsoft Graph connectivity
function Test-GraphConnectivity {
    if ($SkipConnectivityTests) {
        return
    }
    
    Write-Host "`n🌐 Testing Microsoft Graph Connectivity..." -ForegroundColor Yellow
    
    try {
        $context = Get-MgContext -ErrorAction SilentlyContinue
        
        if ($context) {
            Add-ValidationResult -Category "Connectivity" -Check "Microsoft Graph Authentication" -Status "PASS" -Details "Authenticated to tenant: $($context.TenantId)"
            
            # Test permissions
            $scopes = $context.Scopes
            $requiredScopes = @("Application.Read.All", "Application.ReadWrite.All")
            
            foreach ($scope in $requiredScopes) {
                if ($scopes -contains $scope) {
                    Add-ValidationResult -Category "Permissions" -Check "Graph Scope: $scope" -Status "PASS" -Details "Scope available"
                }
                else {
                    Add-ValidationResult -Category "Permissions" -Check "Graph Scope: $scope" -Status "WARN" -Details "Scope not available" -Recommendation "Connect with required scopes: Connect-MgGraph -Scopes '$($requiredScopes -join "', '")'"
                }
            }
        }
        else {
            Add-ValidationResult -Category "Connectivity" -Check "Microsoft Graph Authentication" -Status "WARN" -Details "Not authenticated to Microsoft Graph" -Recommendation "Run Connect-MgGraph with required scopes"
        }
    }
    catch {
        Add-ValidationResult -Category "Connectivity" -Check "Microsoft Graph Authentication" -Status "FAIL" -Details "Error checking Graph authentication: $_"
    }
}

# Test project files
function Test-ProjectFiles {
    Write-Host "`n📁 Checking Project Files..." -ForegroundColor Yellow
    
    $requiredFiles = @(
        "bicep/app-registration.bicep",
        "bicep/parameters/prod.parameters.json",
        "bicep/parameters/dev.parameters.json",
        "powershell/Deploy-AppRegistration.ps1",
        "powershell/Test-AppRegistration.ps1",
        "powershell/Remove-AppRegistration.ps1"
    )
    
    foreach ($file in $requiredFiles) {
        $fullPath = Join-Path $PSScriptRoot "..\$file"
        
        if (Test-Path $fullPath) {
            Add-ValidationResult -Category "Files" -Check $file -Status "PASS" -Details "File exists"
        }
        else {
            Add-ValidationResult -Category "Files" -Check $file -Status "FAIL" -Details "File missing" -Recommendation "Ensure all project files are present"
        }
    }
}

# Test Bicep CLI (optional)
function Test-BicepCLI {
    Write-Host "`n🔨 Checking Bicep CLI (Optional)..." -ForegroundColor Yellow
    
    try {
        $bicepVersion = & bicep --version 2>$null
        
        if ($LASTEXITCODE -eq 0) {
            Add-ValidationResult -Category "Tools" -Check "Bicep CLI" -Status "PASS" -Details "$bicepVersion"
        }
        else {
            Add-ValidationResult -Category "Tools" -Check "Bicep CLI" -Status "WARN" -Details "Bicep CLI not installed" -Recommendation "Install Bicep CLI for template validation: winget install Microsoft.Bicep"
        }
    }
    catch {
        Add-ValidationResult -Category "Tools" -Check "Bicep CLI" -Status "WARN" -Details "Bicep CLI not found" -Recommendation "Install Bicep CLI for enhanced template support"
    }
}

# Test network connectivity
function Test-NetworkConnectivity {
    if ($SkipConnectivityTests) {
        return
    }
    
    Write-Host "`n🌍 Testing Network Connectivity..." -ForegroundColor Yellow
    
    $endpoints = @(
        @{ Name = "Azure Management"; Url = "https://management.azure.com" },
        @{ Name = "Microsoft Graph"; Url = "https://graph.microsoft.com" },
        @{ Name = "Azure AD"; Url = "https://login.microsoftonline.com" }
    )
    
    foreach ($endpoint in $endpoints) {
        try {
            $response = Invoke-WebRequest -Uri $endpoint.Url -Method Head -TimeoutSec 10 -ErrorAction Stop
            
            if ($response.StatusCode -eq 200) {
                Add-ValidationResult -Category "Network" -Check $endpoint.Name -Status "PASS" -Details "Accessible (HTTP $($response.StatusCode))"
            }
            else {
                Add-ValidationResult -Category "Network" -Check $endpoint.Name -Status "WARN" -Details "Unexpected response (HTTP $($response.StatusCode))"
            }
        }
        catch {
            Add-ValidationResult -Category "Network" -Check $endpoint.Name -Status "FAIL" -Details "Cannot reach endpoint: $_" -Recommendation "Check network connectivity and firewall settings"
        }
    }
}

# Generate validation report
function Generate-ValidationReport {
    if (-not $GenerateReport) {
        return
    }
    
    Write-Host "`n📊 Generating Validation Report..." -ForegroundColor Yellow
    
    $reportPath = ".\validation-report-$(Get-Date -Format 'yyyyMMddHHmmss').html"
    
    $html = @"
<!DOCTYPE html>
<html>
<head>
    <title>Environment Validation Report</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 40px; }
        .header { background-color: #0078d4; color: white; padding: 20px; border-radius: 5px; }
        .summary { background-color: #f3f2f1; padding: 15px; border-radius: 5px; margin: 20px 0; }
        .category { margin: 20px 0; }
        .validation-result { margin: 5px 0; padding: 8px; border-left: 4px solid; }
        .pass { border-color: #107c10; background-color: #f3f9f1; }
        .fail { border-color: #d13438; background-color: #fdf3f4; }
        .warn { border-color: #ffb900; background-color: #fffef7; }
        .status { font-weight: bold; }
    </style>
</head>
<body>
    <div class="header">
        <h1>Microsoft 365 Copilot App Registration - Environment Validation Report</h1>
        <p>Generated: $(Get-Date)</p>
    </div>
    
    <div class="summary">
        <h2>Summary</h2>
        <p>Total Checks: $($validationResults.Count)</p>
        <p>Passed: $($validationResults | Where-Object Status -eq 'PASS' | Measure-Object | Select-Object -ExpandProperty Count)</p>
        <p>Failed: $($validationResults | Where-Object Status -eq 'FAIL' | Measure-Object | Select-Object -ExpandProperty Count)</p>
        <p>Warnings: $($validationResults | Where-Object Status -eq 'WARN' | Measure-Object | Select-Object -ExpandProperty Count)</p>
    </div>
"@
    
    # Group results by category
    $categories = $validationResults | Group-Object Category
    
    foreach ($category in $categories) {
        $html += "<div class='category'><h2>$($category.Name)</h2>"
        
        foreach ($result in $category.Group) {
            $cssClass = $result.Status.ToLower()
            $html += @"
        <div class="validation-result $cssClass">
            <div class="status">[$($result.Status)] $($result.Check)</div>
            <div>$($result.Details)</div>
            $(if ($result.Recommendation) { "<div><strong>Recommendation:</strong> $($result.Recommendation)</div>" })
        </div>
"@
        }
        
        $html += "</div>"
    }
    
    $html += "</body></html>"
    
    $html | Out-File -FilePath $reportPath -Encoding UTF8
    Write-Host "✅ Report generated: $reportPath" -ForegroundColor Green
}

# Main execution
try {
    Test-PowerShellVersion
    Test-RequiredModules
    Test-ExecutionPolicy
    Test-ProjectFiles
    Test-BicepCLI
    Test-AzureConnectivity
    Test-GraphConnectivity
    Test-NetworkConnectivity
    
    Generate-ValidationReport
    
    # Final summary
    $endTime = Get-Date
    $duration = $endTime - $startTime
    
    Write-Host "`n📊 Validation Summary:" -ForegroundColor Cyan
    Write-Host "  Total Checks: $($validationResults.Count)" -ForegroundColor White
    Write-Host "  Passed: $($validationResults | Where-Object Status -eq 'PASS' | Measure-Object | Select-Object -ExpandProperty Count)" -ForegroundColor Green
    Write-Host "  Failed: $($validationResults | Where-Object Status -eq 'FAIL' | Measure-Object | Select-Object -ExpandProperty Count)" -ForegroundColor Red
    Write-Host "  Warnings: $($validationResults | Where-Object Status -eq 'WARN' | Measure-Object | Select-Object -ExpandProperty Count)" -ForegroundColor Yellow
    Write-Host "  Duration: $($duration.ToString('mm\:ss'))" -ForegroundColor White
    
    $failedChecks = $validationResults | Where-Object Status -eq 'FAIL'
    if ($failedChecks) {
        Write-Host "`n❌ Environment validation completed with failures. Please address the failed checks before deployment." -ForegroundColor Red
        exit 1
    }
    else {
        Write-Host "`n✅ Environment validation completed successfully! You can proceed with deployment." -ForegroundColor Green
    }
}
catch {
    Write-Error "❌ Validation failed: $_"
    exit 1
}
