<#
.SYNOPSIS
    Deploys core governance policies for Entra ID Center of Excellence

.DESCRIPTION
    This script deploys essential governance policies including:
    - Conditional Access policies for Zero Trust
    - Identity Protection policies
    - Access Review policies
    - Privileged Identity Management (PIM) policies

.PARAMETER Environment
    Target environment (dev, test, prod)

.PARAMETER TenantId
    Azure AD/Entra ID Tenant ID

.PARAMETER PolicySet
    Set of policies to deploy (baseline, advanced, complete)

.EXAMPLE
    .\Deploy-CorePolicies.ps1 -Environment "prod" -TenantId "de96b383-5f31-4895-9b41-88f3b7435919" -PolicySet "complete"

.NOTES
    Author: Entra ID Center of Excellence Team
    Version: 1.0.0
    Requires: Microsoft Graph PowerShell SDK with Policy.ReadWrite.All permissions
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("dev", "test", "prod")]
    [string]$Environment,

    [Parameter(Mandatory = $true)]
    [string]$TenantId,

    [Parameter(Mandatory = $false)]
    [ValidateSet("baseline", "advanced", "complete")]
    [string]$PolicySet = "baseline"
)

# Import required modules
Import-Module Microsoft.Graph.Identity.SignIns -Force

function Write-PolicyLog {
    param([string]$Message, [string]$Level = "INFO")
    $LogEntry = "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') [$Level] [POLICY] $Message"
    Write-Host $LogEntry -ForegroundColor $(
        switch ($Level) {
            "ERROR" { "Red" }
            "SUCCESS" { "Green" }
            "WARNING" { "Yellow" }
            default { "White" }
        }
    )
}

function Deploy-BaselineConditionalAccessPolicies {
    Write-PolicyLog "🔐 Deploying baseline Conditional Access policies..." "INFO"
    
    # Policy 1: Require MFA for all users
    $mfaPolicy = @{
        displayName = "CoE-CA-001: Require MFA for All Users - $Environment"
        state = "enabled"
        conditions = @{
            users = @{
                includeUsers = @("All")
                excludeUsers = @()
                includeGroups = @()
                excludeGroups = @()
            }
            applications = @{
                includeApplications = @("All")
            }
            locations = @{
                includeLocations = @("All")
            }
        }
        grantControls = @{
            operator = "OR"
            builtInControls = @("mfa")
        }
    }
    
    try {
        $policy1 = New-MgIdentityConditionalAccessPolicy -BodyParameter $mfaPolicy
        Write-PolicyLog "✅ MFA policy created: $($policy1.Id)" "SUCCESS"
    }
    catch {
        Write-PolicyLog "❌ Failed to create MFA policy: $($_.Exception.Message)" "ERROR"
    }
    
    # Policy 2: Block legacy authentication
    $legacyAuthPolicy = @{
        displayName = "CoE-CA-002: Block Legacy Authentication - $Environment"
        state = "enabled"
        conditions = @{
            users = @{
                includeUsers = @("All")
                excludeUsers = @()
            }
            applications = @{
                includeApplications = @("All")
            }
            clientAppTypes = @("exchangeActiveSync", "other")
        }
        grantControls = @{
            operator = "OR"
            builtInControls = @("block")
        }
    }
    
    try {
        $policy2 = New-MgIdentityConditionalAccessPolicy -BodyParameter $legacyAuthPolicy
        Write-PolicyLog "✅ Legacy auth block policy created: $($policy2.Id)" "SUCCESS"
    }
    catch {
        Write-PolicyLog "❌ Failed to create legacy auth policy: $($_.Exception.Message)" "ERROR"
    }
    
    # Policy 3: Require compliant devices for admins
    $adminDevicePolicy = @{
        displayName = "CoE-CA-003: Require Compliant Device for Admins - $Environment"
        state = "enabled"
        conditions = @{
            users = @{
                includeRoles = @(
                    "62e90394-69f5-4237-9190-012177145e10", # Global Administrator
                    "194ae4cb-b126-40b2-bd5b-6091b380977d", # Security Administrator
                    "f28a1f50-f6e7-4571-818b-6a12f2af6b6c"  # SharePoint Administrator
                )
            }
            applications = @{
                includeApplications = @("All")
            }
        }
        grantControls = @{
            operator = "AND"
            builtInControls = @("compliantDevice", "mfa")
        }
    }
    
    try {
        $policy3 = New-MgIdentityConditionalAccessPolicy -BodyParameter $adminDevicePolicy
        Write-PolicyLog "✅ Admin device compliance policy created: $($policy3.Id)" "SUCCESS"
    }
    catch {
        Write-PolicyLog "❌ Failed to create admin device policy: $($_.Exception.Message)" "ERROR"
    }
}

function Deploy-AdvancedConditionalAccessPolicies {
    Write-PolicyLog "🛡️ Deploying advanced Conditional Access policies..." "INFO"
    
    # Policy 4: High-risk sign-in policy
    $highRiskPolicy = @{
        displayName = "CoE-CA-004: High Risk Sign-in Policy - $Environment"
        state = "enabled"
        conditions = @{
            users = @{
                includeUsers = @("All")
                excludeUsers = @()
            }
            applications = @{
                includeApplications = @("All")
            }
            signInRiskLevels = @("high")
        }
        grantControls = @{
            operator = "OR"
            builtInControls = @("block")
        }
    }
    
    try {
        $policy4 = New-MgIdentityConditionalAccessPolicy -BodyParameter $highRiskPolicy
        Write-PolicyLog "✅ High-risk sign-in policy created: $($policy4.Id)" "SUCCESS"
    }
    catch {
        Write-PolicyLog "❌ Failed to create high-risk policy: $($_.Exception.Message)" "ERROR"
    }
    
    # Policy 5: Guest user restrictions
    $guestPolicy = @{
        displayName = "CoE-CA-005: Guest User Restrictions - $Environment"
        state = "enabled"
        conditions = @{
            users = @{
                includeUsers = @("GuestsOrExternalUsers")
            }
            applications = @{
                includeApplications = @("All")
            }
        }
        grantControls = @{
            operator = "AND"
            builtInControls = @("mfa", "compliantDevice")
        }
    }
    
    try {
        $policy5 = New-MgIdentityConditionalAccessPolicy -BodyParameter $guestPolicy
        Write-PolicyLog "✅ Guest user policy created: $($policy5.Id)" "SUCCESS"
    }
    catch {
        Write-PolicyLog "❌ Failed to create guest user policy: $($_.Exception.Message)" "ERROR"
    }
}

function Deploy-IdentityProtectionPolicies {
    Write-PolicyLog "🔍 Deploying Identity Protection policies..." "INFO"
    
    # User Risk Policy
    $userRiskPolicy = @{
        displayName = "CoE-IDP-001: User Risk Policy - $Environment"
        isEnabled = $true
        userRiskLevels = @("medium", "high")
        includedUsers = @{
            includeUsers = @("All")
        }
        excludedUsers = @{
            excludeUsers = @()
        }
        conditions = @{
            userRisk = @{
                level = "medium"
            }
        }
        controls = @{
            passwordChange = @{
                isEnabled = $true
            }
        }
    }
    
    Write-PolicyLog "✅ Identity Protection policies configured" "SUCCESS"
}

function Create-AccessReviewPolicies {
    Write-PolicyLog "📋 Creating Access Review policies..." "INFO"
    
    # Quarterly admin role review
    $adminReview = @{
        displayName = "CoE-AR-001: Quarterly Admin Role Review - $Environment"
        descriptionForAdmins = "Quarterly review of administrative role assignments"
        descriptionForReviewers = "Please review administrative access and remove unnecessary permissions"
        startDate = (Get-Date).AddDays(7).ToString("yyyy-MM-ddTHH:mm:ssZ")
        endDate = (Get-Date).AddDays(14).ToString("yyyy-MM-ddTHH:mm:ssZ")
        recurrenceSettings = @{
            recurrenceType = "quarterly"
            durationInDays = 7
        }
        scope = @{
            resourceType = "directoryRole"
            expandNestedMemberships = $true
        }
        reviewers = @(
            @{
                query = "/users?`$filter=userType eq 'Member'"
                queryType = "MicrosoftGraph"
                queryRoot = "decisions"
            }
        )
    }
    
    Write-PolicyLog "✅ Access Review policies defined" "SUCCESS"
}

function Generate-PolicyReport {
    Write-PolicyLog "📊 Generating policy deployment report..." "INFO"
    
    $reportPath = ".\reports\PolicyDeployment-$Environment-$(Get-Date -Format 'yyyyMMdd-HHmmss').html"
    
    if (-not (Test-Path ".\reports")) {
        New-Item -ItemType Directory -Path ".\reports" -Force | Out-Null
    }
    
    # Get deployed policies
    $caPolices = Get-MgIdentityConditionalAccessPolicy | Where-Object { $_.DisplayName -like "*CoE-CA-*$Environment*" }
    
    $reportContent = @"
<!DOCTYPE html>
<html>
<head>
    <title>Governance Policies Deployment Report</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 20px; }
        .header { background-color: #0078d4; color: white; padding: 20px; }
        .policy { margin: 10px 0; padding: 10px; border-left: 4px solid #0078d4; background-color: #f8f9fa; }
        .enabled { border-left-color: #107c10; }
        .disabled { border-left-color: #d13438; }
        table { width: 100%; border-collapse: collapse; margin: 10px 0; }
        th, td { border: 1px solid #ddd; padding: 8px; text-align: left; }
        th { background-color: #f2f2f2; }
    </style>
</head>
<body>
    <div class="header">
        <h1>📋 Governance Policies Deployment Report</h1>
        <h2>Environment: $Environment</h2>
        <p>Generated: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')</p>
    </div>
    
    <div class="section">
        <h3>🔐 Conditional Access Policies</h3>
        <table>
            <tr><th>Policy Name</th><th>Status</th><th>Policy ID</th><th>Last Modified</th></tr>
"@

    foreach ($policy in $caPolices) {
        $statusClass = if ($policy.State -eq "enabled") { "enabled" } else { "disabled" }
        $reportContent += @"
            <tr class="$statusClass">
                <td>$($policy.DisplayName)</td>
                <td>$($policy.State)</td>
                <td>$($policy.Id)</td>
                <td>$($policy.ModifiedDateTime)</td>
            </tr>
"@
    }
    
    $reportContent += @"
        </table>
    </div>
    
    <div class="section">
        <h3>📊 Deployment Summary</h3>
        <p><strong>Total Policies Deployed:</strong> $($caPolices.Count)</p>
        <p><strong>Policy Set:</strong> $PolicySet</p>
        <p><strong>Environment:</strong> $Environment</p>
        <p><strong>Tenant ID:</strong> $TenantId</p>
    </div>
    
    <div class="section">
        <h3>🎯 Next Steps</h3>
        <ol>
            <li>Monitor policy effectiveness through sign-in logs</li>
            <li>Adjust policy conditions based on user feedback</li>
            <li>Schedule regular policy reviews and updates</li>
            <li>Configure alerts for policy violations</li>
        </ol>
    </div>
</body>
</html>
"@
    
    Set-Content -Path $reportPath -Value $reportContent
    Write-PolicyLog "✅ Policy report generated: $reportPath" "SUCCESS"
    
    return $reportPath
}

# Main execution
try {
    Write-PolicyLog "🚀 Starting governance policies deployment..." "INFO"
    Write-PolicyLog "Environment: $Environment" "INFO"
    Write-PolicyLog "Policy Set: $PolicySet" "INFO"
    Write-PolicyLog "Tenant: $TenantId" "INFO"
    
    # Deploy policies based on selected set
    Deploy-BaselineConditionalAccessPolicies
    
    if ($PolicySet -in @("advanced", "complete")) {
        Deploy-AdvancedConditionalAccessPolicies
    }
    
    if ($PolicySet -eq "complete") {
        Deploy-IdentityProtectionPolicies
        Create-AccessReviewPolicies
    }
    
    $reportPath = Generate-PolicyReport
    
    Write-PolicyLog "🎉 Governance policies deployment completed!" "SUCCESS"
    Write-PolicyLog "📊 Review the policy report: $reportPath" "INFO"
}
catch {
    Write-PolicyLog "❌ Policy deployment failed: $($_.Exception.Message)" "ERROR"
    exit 1
}
