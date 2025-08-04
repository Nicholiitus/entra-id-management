<#
.SYNOPSIS
    Validates and tests Microsoft 365 Copilot app registration functionality

.DESCRIPTION
    This script performs comprehensive validation of the deployed app registration,
    including permissions, security configuration, and connectivity tests.

.PARAMETER AppId
    The Application (client) ID of the app registration to test

.PARAMETER Environment
    The environment being tested (dev, test, prod)

.PARAMETER IncludePermissionTest
    Include API permission validation tests

.PARAMETER GenerateReport
    Generate a detailed validation report

.EXAMPLE
    .\Test-AppRegistration.ps1 -AppId "12345678-1234-1234-1234-123456789012" -Environment "prod"

.EXAMPLE
    .\Test-AppRegistration.ps1 -AppId "12345678-1234-1234-1234-123456789012" -IncludePermissionTest -GenerateReport

.NOTES
    Author: Center of Excellence Team
    Version: 1.0.0
    Requires: Microsoft Graph PowerShell module, appropriate permissions
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$AppId,
    
    [Parameter(Mandatory = $false)]
    [ValidateSet("dev", "test", "prod")]
    [string]$Environment = "prod",
    
    [Parameter(Mandatory = $false)]
    [switch]$IncludePermissionTest,
    
    [Parameter(Mandatory = $false)]
    [switch]$GenerateReport
)

# Error handling
$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

# Import required modules
try {
    Import-Module Microsoft.Graph.Authentication -Force -ErrorAction Stop
    Import-Module Microsoft.Graph.Applications -Force -ErrorAction Stop
    Import-Module Microsoft.Graph.Users -Force -ErrorAction Stop
}
catch {
    Write-Error "Failed to import required modules. Please ensure Microsoft Graph PowerShell modules are installed."
    exit 1
}

# Test results collection
$testResults = @()
$startTime = Get-Date

Write-Host "🧪 Starting Microsoft 365 Copilot App Registration Validation" -ForegroundColor Green
Write-Host "App ID: $AppId" -ForegroundColor Cyan
Write-Host "Environment: $Environment" -ForegroundColor Cyan
Write-Host "Start Time: $($startTime.ToString('yyyy-MM-dd HH:mm:ss'))" -ForegroundColor Cyan

# Helper function to add test results
function Add-TestResult {
    param(
        [string]$TestName,
        [string]$Status,
        [string]$Details,
        [string]$Recommendation = ""
    )
    
    $result = [PSCustomObject]@{
        TestName = $TestName
        Status = $Status
        Details = $Details
        Recommendation = $Recommendation
        Timestamp = Get-Date
    }
    
    $script:testResults += $result
    
    $color = switch ($Status) {
        "PASS" { "Green" }
        "FAIL" { "Red" }
        "WARN" { "Yellow" }
        default { "White" }
    }
    
    Write-Host "  [$Status] $TestName" -ForegroundColor $color
    if ($Details) {
        Write-Host "      $Details" -ForegroundColor Gray
    }
    if ($Recommendation) {
        Write-Host "      💡 $Recommendation" -ForegroundColor Cyan
    }
}

# Test 1: Authentication and Graph connectivity
function Test-GraphAuthentication {
    Write-Host "`n🔐 Testing Microsoft Graph Authentication..." -ForegroundColor Yellow
    
    try {
        $context = Get-MgContext
        if (-not $context) {
            Connect-MgGraph -Scopes "Application.Read.All", "Directory.Read.All" -NoWelcome
            $context = Get-MgContext
        }
        
        Add-TestResult -TestName "Microsoft Graph Authentication" -Status "PASS" -Details "Successfully authenticated to Microsoft Graph"
        return $true
    }
    catch {
        Add-TestResult -TestName "Microsoft Graph Authentication" -Status "FAIL" -Details "Failed to authenticate: $_" -Recommendation "Run Connect-MgGraph with appropriate scopes"
        return $false
    }
}

# Test 2: App registration existence and basic properties
function Test-AppRegistrationExists {
    Write-Host "`n🔍 Testing App Registration Existence..." -ForegroundColor Yellow
    
    try {
        $app = Get-MgApplication -Filter "appId eq '$AppId'"
        
        if ($app) {
            Add-TestResult -TestName "App Registration Exists" -Status "PASS" -Details "App found: $($app.DisplayName)"
            
            # Test basic properties
            if ($app.DisplayName -like "*Microsoft 365 Copilot*") {
                Add-TestResult -TestName "App Naming Convention" -Status "PASS" -Details "Follows naming convention"
            }
            else {
                Add-TestResult -TestName "App Naming Convention" -Status "WARN" -Details "Name doesn't follow convention" -Recommendation "Consider renaming to include 'Microsoft 365 Copilot'"
            }
            
            return $app
        }
        else {
            Add-TestResult -TestName "App Registration Exists" -Status "FAIL" -Details "App registration not found" -Recommendation "Verify App ID and ensure app is deployed"
            return $null
        }
    }
    catch {
        Add-TestResult -TestName "App Registration Exists" -Status "FAIL" -Details "Error retrieving app: $_"
        return $null
    }
}

# Test 3: Service principal existence
function Test-ServicePrincipal {
    param($AppId)
    
    Write-Host "`n🔧 Testing Service Principal..." -ForegroundColor Yellow
    
    try {
        $sp = Get-MgServicePrincipal -Filter "appId eq '$AppId'"
        
        if ($sp) {
            Add-TestResult -TestName "Service Principal Exists" -Status "PASS" -Details "Service principal found: $($sp.DisplayName)"
            return $sp
        }
        else {
            Add-TestResult -TestName "Service Principal Exists" -Status "FAIL" -Details "Service principal not found" -Recommendation "Create service principal for the application"
            return $null
        }
    }
    catch {
        Add-TestResult -TestName "Service Principal Exists" -Status "FAIL" -Details "Error retrieving service principal: $_"
        return $null
    }
}

# Test 4: Required permissions
function Test-RequiredPermissions {
    param($Application)
    
    Write-Host "`n🔑 Testing Required Permissions..." -ForegroundColor Yellow
    
    $requiredPermissions = @(
        @{ ResourceAppId = "00000003-0000-0000-c000-000000000000"; PermissionId = "06a5fe6d-c49d-46a7-b082-56b1b14103c7"; PermissionName = "Repository.Read.All" },
        @{ ResourceAppId = "00000003-0000-0000-c000-000000000000"; PermissionId = "e1fe6dd8-ba31-4d61-89e7-88639da4683d"; PermissionName = "User.Read" }
    )
    
    foreach ($permission in $requiredPermissions) {
        $found = $false
        
        foreach ($resourceAccess in $Application.RequiredResourceAccess) {
            if ($resourceAccess.ResourceAppId -eq $permission.ResourceAppId) {
                $permissionFound = $resourceAccess.ResourceAccess | Where-Object { $_.Id -eq $permission.PermissionId }
                if ($permissionFound) {
                    Add-TestResult -TestName "Permission: $($permission.PermissionName)" -Status "PASS" -Details "Permission configured correctly"
                    $found = $true
                    break
                }
            }
        }
        
        if (-not $found) {
            Add-TestResult -TestName "Permission: $($permission.PermissionName)" -Status "FAIL" -Details "Required permission not found" -Recommendation "Add $($permission.PermissionName) permission to the application"
        }
    }
}

# Test 5: Security configuration
function Test-SecurityConfiguration {
    param($Application)
    
    Write-Host "`n🛡️ Testing Security Configuration..." -ForegroundColor Yellow
    
    # Check sign-in audience
    if ($Application.SignInAudience -eq "AzureADMyOrg") {
        Add-TestResult -TestName "Sign-in Audience" -Status "PASS" -Details "Restricted to organization only"
    }
    else {
        Add-TestResult -TestName "Sign-in Audience" -Status "WARN" -Details "Sign-in audience: $($Application.SignInAudience)" -Recommendation "Consider restricting to 'AzureADMyOrg' for better security"
    }
    
    # Check API version
    if ($Application.Api.RequestedAccessTokenVersion -eq 2) {
        Add-TestResult -TestName "Access Token Version" -Status "PASS" -Details "Using v2.0 tokens"
    }
    else {
        Add-TestResult -TestName "Access Token Version" -Status "WARN" -Details "Using v1.0 tokens" -Recommendation "Upgrade to v2.0 access tokens"
    }
    
    # Check certificate authentication
    if ($Application.KeyCredentials -and $Application.KeyCredentials.Count -gt 0) {
        Add-TestResult -TestName "Certificate Authentication" -Status "PASS" -Details "Certificate-based authentication configured"
    }
    else {
        Add-TestResult -TestName "Certificate Authentication" -Status "WARN" -Details "No certificates configured" -Recommendation "Consider using certificate-based authentication for enhanced security"
    }
}

# Test 6: Compliance and governance
function Test-ComplianceGovernance {
    param($Application)
    
    Write-Host "`n📋 Testing Compliance and Governance..." -ForegroundColor Yellow
    
    # Check tags
    if ($Application.Tags -and $Application.Tags.Count -gt 0) {
        Add-TestResult -TestName "Application Tags" -Status "PASS" -Details "Tags configured for governance"
        
        $expectedTags = @("CenterOfExcellence", "Microsoft365Copilot")
        foreach ($tag in $expectedTags) {
            if ($Application.Tags -contains $tag) {
                Add-TestResult -TestName "Tag: $tag" -Status "PASS" -Details "Required tag present"
            }
            else {
                Add-TestResult -TestName "Tag: $tag" -Status "WARN" -Details "Required tag missing" -Recommendation "Add '$tag' tag for proper governance"
            }
        }
    }
    else {
        Add-TestResult -TestName "Application Tags" -Status "WARN" -Details "No tags configured" -Recommendation "Add governance tags for compliance tracking"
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
    <title>Microsoft 365 Copilot App Registration Validation Report</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 40px; }
        .header { background-color: #0078d4; color: white; padding: 20px; border-radius: 5px; }
        .summary { background-color: #f3f2f1; padding: 15px; border-radius: 5px; margin: 20px 0; }
        .test-result { margin: 10px 0; padding: 10px; border-left: 4px solid; }
        .pass { border-color: #107c10; background-color: #f3f9f1; }
        .fail { border-color: #d13438; background-color: #fdf3f4; }
        .warn { border-color: #ffb900; background-color: #fffef7; }
        .status { font-weight: bold; }
        .timestamp { color: #666; font-size: 0.9em; }
    </style>
</head>
<body>
    <div class="header">
        <h1>Microsoft 365 Copilot App Registration Validation Report</h1>
        <p>App ID: $AppId</p>
        <p>Environment: $Environment</p>
        <p>Generated: $(Get-Date)</p>
    </div>
    
    <div class="summary">
        <h2>Summary</h2>
        <p>Total Tests: $($testResults.Count)</p>
        <p>Passed: $($testResults | Where-Object Status -eq 'PASS' | Measure-Object | Select-Object -ExpandProperty Count)</p>
        <p>Failed: $($testResults | Where-Object Status -eq 'FAIL' | Measure-Object | Select-Object -ExpandProperty Count)</p>
        <p>Warnings: $($testResults | Where-Object Status -eq 'WARN' | Measure-Object | Select-Object -ExpandProperty Count)</p>
    </div>
    
    <h2>Detailed Results</h2>
"@
    
    foreach ($result in $testResults) {
        $cssClass = $result.Status.ToLower()
        $html += @"
    <div class="test-result $cssClass">
        <div class="status">[$($result.Status)] $($result.TestName)</div>
        <div>$($result.Details)</div>
        $(if ($result.Recommendation) { "<div><strong>Recommendation:</strong> $($result.Recommendation)</div>" })
        <div class="timestamp">$($result.Timestamp)</div>
    </div>
"@
    }
    
    $html += @"
</body>
</html>
"@
    
    $html | Out-File -FilePath $reportPath -Encoding UTF8
    Add-TestResult -TestName "Validation Report" -Status "PASS" -Details "Report generated: $reportPath"
}

# Main execution
try {
    if (-not (Test-GraphAuthentication)) {
        exit 1
    }
    
    $application = Test-AppRegistrationExists
    if (-not $application) {
        exit 1
    }
    
    $servicePrincipal = Test-ServicePrincipal -AppId $AppId
    
    if ($IncludePermissionTest) {
        Test-RequiredPermissions -Application $application
    }
    
    Test-SecurityConfiguration -Application $application
    Test-ComplianceGovernance -Application $application
    
    Generate-ValidationReport
    
    # Final summary
    $endTime = Get-Date
    $duration = $endTime - $startTime
    
    Write-Host "`n📊 Validation Summary:" -ForegroundColor Cyan
    Write-Host "  Total Tests: $($testResults.Count)" -ForegroundColor White
    Write-Host "  Passed: $($testResults | Where-Object Status -eq 'PASS' | Measure-Object | Select-Object -ExpandProperty Count)" -ForegroundColor Green
    Write-Host "  Failed: $($testResults | Where-Object Status -eq 'FAIL' | Measure-Object | Select-Object -ExpandProperty Count)" -ForegroundColor Red
    Write-Host "  Warnings: $($testResults | Where-Object Status -eq 'WARN' | Measure-Object | Select-Object -ExpandProperty Count)" -ForegroundColor Yellow
    Write-Host "  Duration: $($duration.ToString('mm\:ss'))" -ForegroundColor White
    
    $failedTests = $testResults | Where-Object Status -eq 'FAIL'
    if ($failedTests) {
        Write-Host "`n❌ Validation completed with failures. Please review and address the failed tests." -ForegroundColor Red
        exit 1
    }
    else {
        Write-Host "`n✅ Validation completed successfully!" -ForegroundColor Green
    }
}
catch {
    Write-Error "❌ Validation failed: $_"
    exit 1
}
