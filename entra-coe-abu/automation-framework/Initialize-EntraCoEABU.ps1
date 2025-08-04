<#
.SYNOPSIS
    Initializes the Entra ID Center of Excellence Automated Business Unit (CoE ABU)

.DESCRIPTION
    This script sets up the complete Entra ID CoE ABU framework including:
    - Core identity services configuration
    - Automation framework deployment
    - Governance policies setup
    - Monitoring and analytics initialization
    - Security baseline implementation

.PARAMETER Environment
    Target environment (dev, test, prod)

.PARAMETER TenantId
    Azure AD/Entra ID Tenant ID

.PARAMETER SubscriptionId
    Azure subscription ID for resource deployment

.PARAMETER Location
    Azure region for resource deployment

.PARAMETER Force
    Force initialization even if already configured

.EXAMPLE
    .\Initialize-EntraCoEABU.ps1 -Environment "prod" -TenantId "de96b383-5f31-4895-9b41-88f3b7435919"

.NOTES
    Author: Entra ID Center of Excellence Team
    Version: 1.0.0
    Last Updated: August 4, 2025
    Requires: PowerShell 7+, Azure PowerShell, Microsoft Graph PowerShell SDK
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("dev", "test", "prod")]
    [string]$Environment,

    [Parameter(Mandatory = $true)]
    [ValidateScript({
        if ($_ -match '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') {
            $true
        } else {
            throw "TenantId must be a valid GUID format"
        }
    })]
    [string]$TenantId,

    [Parameter(Mandatory = $false)]
    [ValidateScript({
        if ($_ -match '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$') {
            $true
        } else {
            throw "SubscriptionId must be a valid GUID format"
        }
    })]
    [string]$SubscriptionId,

    [Parameter(Mandatory = $false)]
    [ValidateSet("eastus", "westus", "westus2", "eastus2", "centralus", "westeurope", "northeurope")]
    [string]$Location = "eastus",

    [Parameter(Mandatory = $false)]
    [switch]$Force
)

# Initialize logging
$LogPath = ".\logs\EntraCoEABU-Init-$(Get-Date -Format 'yyyyMMdd-HHmmss').log"
if (-not (Test-Path ".\logs")) {
    New-Item -ItemType Directory -Path ".\logs" -Force | Out-Null
}

function Write-Log {
    param([string]$Message, [string]$Level = "INFO")
    $LogEntry = "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') [$Level] $Message"
    Write-Host $LogEntry
    Add-Content -Path $LogPath -Value $LogEntry
}

function Test-Prerequisites {
    Write-Log "🔍 Checking prerequisites..." "INFO"
    
    $errors = @()
    
    # Check PowerShell version
    if ($PSVersionTable.PSVersion.Major -lt 7) {
        $errors += "PowerShell 7+ is required"
    }
    
    # Check required modules
    $requiredModules = @("Az.Accounts", "Az.Resources", "Microsoft.Graph.Authentication", "Microsoft.Graph.Applications")
    foreach ($module in $requiredModules) {
        if (-not (Get-Module -ListAvailable -Name $module)) {
            $errors += "Required module '$module' is not installed"
        }
    }
    
    if ($errors.Count -gt 0) {
        Write-Log "❌ Prerequisites check failed:" "ERROR"
        $errors | ForEach-Object { Write-Log "  - $_" "ERROR" }
        throw "Prerequisites not met. Please install required modules and PowerShell 7+"
    }
    
    Write-Log "✅ Prerequisites check passed" "SUCCESS"
}

function Initialize-Authentication {
    Write-Log "🔐 Initializing authentication..." "INFO"
    
    try {
        # Connect to Microsoft Graph
        Connect-MgGraph -TenantId $TenantId -Scopes @(
            "Application.ReadWrite.All",
            "Directory.ReadWrite.All",
            "Policy.ReadWrite.All",
            "RoleManagement.ReadWrite.Directory"
        ) -NoWelcome
        
        # Connect to Azure if subscription provided
        if ($SubscriptionId) {
            Connect-AzAccount -TenantId $TenantId -SubscriptionId $SubscriptionId | Out-Null
        }
        
        Write-Log "✅ Authentication successful" "SUCCESS"
    }
    catch {
        Write-Log "❌ Authentication failed: $($_.Exception.Message)" "ERROR"
        throw
    }
}

function Deploy-CoreServices {
    Write-Log "🔧 Deploying core services..." "INFO"
    
    try {
        # Create core service principals and app registrations
        $coreServices = @(
            @{
                Name = "EntraCoE-IdentityLifecycle-$Environment"
                Description = "Automated identity lifecycle management service"
                Permissions = @("User.ReadWrite.All", "Group.ReadWrite.All")
            },
            @{
                Name = "EntraCoE-AccessGovernance-$Environment" 
                Description = "Access governance and review automation service"
                Permissions = @("AccessReview.ReadWrite.All", "RoleManagement.ReadWrite.Directory")
            },
            @{
                Name = "EntraCoE-SecurityMonitoring-$Environment"
                Description = "Security monitoring and alerting service"
                Permissions = @("SecurityEvents.Read.All", "AuditLog.Read.All")
            }
        )
        
        foreach ($service in $coreServices) {
            Write-Log "  📝 Creating service: $($service.Name)" "INFO"
            
            # Create app registration (simplified for demo)
            $appBody = @{
                displayName = $service.Name
                description = $service.Description
                signInAudience = "AzureADMyOrg"
            }
            
            $app = New-MgApplication -BodyParameter $appBody
            Write-Log "    ✅ App registration created: $($app.AppId)" "SUCCESS"
            
            # Create service principal
            $spBody = @{
                appId = $app.AppId
            }
            
            $sp = New-MgServicePrincipal -BodyParameter $spBody
            Write-Log "    ✅ Service principal created: $($sp.Id)" "SUCCESS"
        }
        
        Write-Log "✅ Core services deployment completed" "SUCCESS"
    }
    catch {
        Write-Log "❌ Core services deployment failed: $($_.Exception.Message)" "ERROR"
        throw
    }
}

function Setup-GovernancePolicies {
    Write-Log "📋 Setting up governance policies..." "INFO"
    
    try {
        # Deploy conditional access policies
        & ".\governance-policies\Deploy-CorePolicies.ps1" -Environment $Environment -TenantId $TenantId
        
        Write-Log "✅ Governance policies setup completed" "SUCCESS"
    }
    catch {
        Write-Log "❌ Governance policies setup failed: $($_.Exception.Message)" "ERROR"
        throw
    }
}

function Initialize-Monitoring {
    Write-Log "📊 Initializing monitoring and analytics..." "INFO"
    
    try {
        # Setup monitoring infrastructure
        & ".\monitoring-analytics\Setup-Monitoring.ps1" -Environment $Environment -TenantId $TenantId
        
        Write-Log "✅ Monitoring initialization completed" "SUCCESS"
    }
    catch {
        Write-Log "❌ Monitoring initialization failed: $($_.Exception.Message)" "ERROR"
        throw
    }
}

function Deploy-SecurityBaselines {
    Write-Log "🔒 Deploying security baselines..." "INFO"
    
    try {
        # Deploy security configurations
        & ".\security-compliance\Deploy-SecurityBaselines.ps1" -Environment $Environment -TenantId $TenantId
        
        Write-Log "✅ Security baselines deployment completed" "SUCCESS"
    }
    catch {
        Write-Log "❌ Security baselines deployment failed: $($_.Exception.Message)" "ERROR"
        throw
    }
}

function Generate-InitializationReport {
    Write-Log "📄 Generating initialization report..." "INFO"
    
    $reportPath = ".\reports\EntraCoEABU-InitReport-$Environment-$(Get-Date -Format 'yyyyMMdd-HHmmss').html"
    
    if (-not (Test-Path ".\reports")) {
        New-Item -ItemType Directory -Path ".\reports" -Force | Out-Null
    }
    
    $reportContent = @"
<!DOCTYPE html>
<html>
<head>
    <title>Entra ID CoE ABU Initialization Report</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 20px; }
        .header { background-color: #0078d4; color: white; padding: 20px; }
        .section { margin: 20px 0; padding: 15px; border-left: 4px solid #0078d4; }
        .success { color: #107c10; }
        .error { color: #d13438; }
        table { width: 100%; border-collapse: collapse; margin: 10px 0; }
        th, td { border: 1px solid #ddd; padding: 8px; text-align: left; }
        th { background-color: #f2f2f2; }
    </style>
</head>
<body>
    <div class="header">
        <h1>🏢 Entra ID Center of Excellence ABU</h1>
        <h2>Initialization Report - $Environment Environment</h2>
        <p>Generated: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')</p>
    </div>
    
    <div class="section">
        <h3>📊 Deployment Summary</h3>
        <table>
            <tr><th>Component</th><th>Status</th><th>Details</th></tr>
            <tr><td>Core Services</td><td class="success">✅ Deployed</td><td>3 services created</td></tr>
            <tr><td>Governance Policies</td><td class="success">✅ Deployed</td><td>Conditional Access policies active</td></tr>
            <tr><td>Monitoring</td><td class="success">✅ Active</td><td>Real-time monitoring enabled</td></tr>
            <tr><td>Security Baselines</td><td class="success">✅ Applied</td><td>Enterprise security standards</td></tr>
        </table>
    </div>
    
    <div class="section">
        <h3>🎯 Next Steps</h3>
        <ol>
            <li>Review and approve any pending administrative consent requests</li>
            <li>Configure custom branding and user experience</li>
            <li>Setup automated reporting schedules</li>
            <li>Train administrators on the CoE ABU processes</li>
            <li>Schedule first governance review meeting</li>
        </ol>
    </div>
    
    <div class="section">
        <h3>📞 Support Information</h3>
        <p><strong>Environment:</strong> $Environment</p>
        <p><strong>Tenant ID:</strong> $TenantId</p>
        <p><strong>Deployment Location:</strong> $Location</p>
        <p><strong>Log File:</strong> $LogPath</p>
    </div>
</body>
</html>
"@
    
    Set-Content -Path $reportPath -Value $reportContent
    Write-Log "✅ Initialization report generated: $reportPath" "SUCCESS"
    
    # Open report in default browser
    Start-Process $reportPath
}

# Main execution
try {
    Write-Log "🚀 Starting Entra ID CoE ABU initialization..." "INFO" 
    Write-Log "Environment: $Environment" "INFO"
    Write-Log "Tenant: $TenantId" "INFO"
    Write-Log "Location: $Location" "INFO"
    
    Test-Prerequisites
    Initialize-Authentication
    Deploy-CoreServices
    Setup-GovernancePolicies
    Initialize-Monitoring
    Deploy-SecurityBaselines
    Generate-InitializationReport
    
    Write-Log "🎉 Entra ID CoE ABU initialization completed successfully!" "SUCCESS"
    Write-Log "📊 Review the initialization report for next steps" "INFO"
}
catch {
    Write-Log "❌ Initialization failed: $($_.Exception.Message)" "ERROR"
    Write-Log "📋 Check the log file for detailed error information: $LogPath" "INFO"
    exit 1
}
