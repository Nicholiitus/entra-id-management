<#
.SYNOPSIS
    Generates certificates for Microsoft 365 Copilot app registration authentication

.DESCRIPTION
    This script generates self-signed certificates for secure authentication with the
    Microsoft 365 Copilot app registration, following security best practices.

.PARAMETER AppId
    The Application (client) ID for which to generate certificates

.PARAMETER Environment
    The environment (dev, test, prod)

.PARAMETER CertificateName
    Custom name for the certificate

.PARAMETER ValidityPeriod
    Certificate validity period in months (default: 12)

.PARAMETER KeySize
    RSA key size (default: 2048)

.PARAMETER OutputPath
    Path to save the certificate files

.EXAMPLE
    .\generate-certificates.ps1 -AppId "12345678-1234-1234-1234-123456789012" -Environment "prod"

.EXAMPLE
    .\generate-certificates.ps1 -AppId "12345678-1234-1234-1234-123456789012" -ValidityPeriod 24 -KeySize 4096

.NOTES
    Author: Center of Excellence Team
    Version: 1.0.0
    Requires: PowerShell 5.1+ with PKI module
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$AppId,
    
    [Parameter(Mandatory = $true)]
    [ValidateSet("dev", "test", "prod")]
    [string]$Environment,
    
    [Parameter(Mandatory = $false)]
    [string]$CertificateName = "M365Copilot-$Environment-$AppId",
    
    [Parameter(Mandatory = $false)]
    [int]$ValidityPeriod = 12,
    
    [Parameter(Mandatory = $false)]
    [ValidateSet(2048, 4096)]
    [int]$KeySize = 2048,
    
    [Parameter(Mandatory = $false)]
    [string]$OutputPath = ".\certificates"
)

# Error handling
$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

Write-Host "🔐 Microsoft 365 Copilot Certificate Generator" -ForegroundColor Green
Write-Host "App ID: $AppId" -ForegroundColor Cyan
Write-Host "Environment: $Environment" -ForegroundColor Cyan
Write-Host "Certificate Name: $CertificateName" -ForegroundColor Cyan

# Ensure output directory exists
if (-not (Test-Path $OutputPath)) {
    New-Item -ItemType Directory -Path $OutputPath -Force | Out-Null
    Write-Host "📁 Created certificates directory: $OutputPath" -ForegroundColor Green
}

# Generate certificate
function New-AppRegistrationCertificate {
    Write-Host "`n🔨 Generating certificate..." -ForegroundColor Yellow
    
    try {
        # Calculate expiration date
        $notAfter = (Get-Date).AddMonths($ValidityPeriod)
        
        # Create certificate subject
        $subject = "CN=$CertificateName"
        
        # Generate the certificate
        $cert = New-SelfSignedCertificate `
            -Subject $subject `
            -CertStoreLocation "Cert:\CurrentUser\My" `
            -KeyExportPolicy Exportable `
            -KeySpec Signature `
            -KeyUsage DigitalSignature `
            -KeyAlgorithm RSA `
            -KeyLength $KeySize `
            -NotAfter $notAfter `
            -TextExtension @("2.5.29.37={text}1.3.6.1.5.5.7.3.2") `
            -Provider "Microsoft Enhanced RSA and AES Cryptographic Provider"
        
        Write-Host "✅ Certificate generated successfully" -ForegroundColor Green
        Write-Host "   Thumbprint: $($cert.Thumbprint)" -ForegroundColor White
        Write-Host "   Subject: $($cert.Subject)" -ForegroundColor White
        Write-Host "   Expires: $($cert.NotAfter)" -ForegroundColor White
        
        return $cert
    }
    catch {
        Write-Error "Failed to generate certificate: $_"
        throw
    }
}

# Export certificate files
function Export-CertificateFiles {
    param($Certificate)
    
    Write-Host "`n💾 Exporting certificate files..." -ForegroundColor Yellow
    
    try {
        $baseFileName = Join-Path $OutputPath $CertificateName
        
        # Export public certificate (.cer)
        $cerPath = "$baseFileName.cer"
        Export-Certificate -Cert $Certificate -FilePath $cerPath -Type CERT | Out-Null
        Write-Host "✅ Public certificate exported: $cerPath" -ForegroundColor Green
        
        # Export private key (.pfx) - requires password
        $pfxPath = "$baseFileName.pfx"
        $password = Read-Host "Enter password for PFX file" -AsSecureString
        Export-PfxCertificate -Cert $Certificate -FilePath $pfxPath -Password $password | Out-Null
        Write-Host "✅ Private key exported: $pfxPath" -ForegroundColor Green
        
        # Export public key only (.crt)
        $crtPath = "$baseFileName.crt"
        $certBytes = $Certificate.Export([System.Security.Cryptography.X509Certificates.X509ContentType]::Cert)
        [System.IO.File]::WriteAllBytes($crtPath, $certBytes)
        Write-Host "✅ Certificate exported: $crtPath" -ForegroundColor Green
        
        return @{
            CerPath = $cerPath
            PfxPath = $pfxPath
            CrtPath = $crtPath
            Thumbprint = $Certificate.Thumbprint
        }
    }
    catch {
        Write-Error "Failed to export certificate files: $_"
        throw
    }
}

# Generate certificate configuration
function New-CertificateConfiguration {
    param($CertInfo)
    
    Write-Host "`n📝 Generating configuration..." -ForegroundColor Yellow
    
    $config = @{
        AppId = $AppId
        Environment = $Environment
        CertificateName = $CertificateName
        Thumbprint = $CertInfo.Thumbprint
        PublicCertPath = $CertInfo.CerPath
        PrivateCertPath = $CertInfo.PfxPath
        CertificatePath = $CertInfo.CrtPath
        ValidityPeriod = $ValidityPeriod
        KeySize = $KeySize
        GeneratedDate = Get-Date
        ExpiryDate = (Get-Date).AddMonths($ValidityPeriod)
        Usage = "Azure AD App Registration Authentication"
    }
    
    $configPath = Join-Path $OutputPath "$CertificateName-config.json"
    $config | ConvertTo-Json -Depth 5 | Out-File -FilePath $configPath -Encoding UTF8
    
    Write-Host "✅ Configuration saved: $configPath" -ForegroundColor Green
    
    return $config
}

# Generate PowerShell script for app registration update
function New-UpdateScript {
    param($CertInfo)
    
    Write-Host "`n📜 Generating update script..." -ForegroundColor Yellow
    
    $scriptContent = @"
# Update App Registration with Certificate
# Generated: $(Get-Date)
# App ID: $AppId
# Environment: $Environment

# Import required modules
Import-Module Microsoft.Graph.Authentication
Import-Module Microsoft.Graph.Applications

# Authenticate to Microsoft Graph
Connect-MgGraph -Scopes "Application.ReadWrite.All"

# Load certificate
`$cert = Get-Item "Cert:\CurrentUser\My\$($CertInfo.Thumbprint)"

# Prepare key credential
`$keyCredential = @{
    Type = "AsymmetricX509Cert"
    Usage = "Verify"
    DisplayName = "$CertificateName"
    CustomKeyIdentifier = [System.Convert]::ToBase64String(`$cert.GetCertHash())
    Key = [System.Convert]::ToBase64String(`$cert.RawData)
}

# Get app registration
`$app = Get-MgApplication -Filter "appId eq '$AppId'"

if (`$app) {
    # Update app registration with certificate
    `$params = @{
        KeyCredentials = @(`$keyCredential)
    }
    
    Update-MgApplication -ApplicationId `$app.Id -BodyParameter `$params
    Write-Host "✅ App registration updated with certificate" -ForegroundColor Green
}
else {
    Write-Error "App registration not found: $AppId"
}
"@
    
    $scriptPath = Join-Path $OutputPath "Update-AppRegistration-$CertificateName.ps1"
    $scriptContent | Out-File -FilePath $scriptPath -Encoding UTF8
    
    Write-Host "✅ Update script generated: $scriptPath" -ForegroundColor Green
    
    return $scriptPath
}

# Display security instructions
function Show-SecurityInstructions {
    param($CertInfo, $Config)
    
    Write-Host "`n🔒 Security Instructions:" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "1. SECURE STORAGE:" -ForegroundColor Red
    Write-Host "   - Store the PFX file in a secure location" -ForegroundColor White
    Write-Host "   - Use strong passwords for PFX files" -ForegroundColor White
    Write-Host "   - Limit access to certificate files" -ForegroundColor White
    Write-Host ""
    Write-Host "2. DEPLOYMENT:" -ForegroundColor Red
    Write-Host "   - Upload only the .cer file to Azure AD" -ForegroundColor White
    Write-Host "   - Never share the PFX file publicly" -ForegroundColor White
    Write-Host "   - Use secure channels for certificate distribution" -ForegroundColor White
    Write-Host ""
    Write-Host "3. MANAGEMENT:" -ForegroundColor Red
    Write-Host "   - Set calendar reminders for certificate expiry" -ForegroundColor White
    Write-Host "   - Plan certificate rotation before expiry" -ForegroundColor White
    Write-Host "   - Monitor certificate usage in Azure AD logs" -ForegroundColor White
    Write-Host ""
    Write-Host "📋 Certificate Information:" -ForegroundColor Cyan
    Write-Host "   Thumbprint: $($CertInfo.Thumbprint)" -ForegroundColor White
    Write-Host "   Expires: $($Config.ExpiryDate)" -ForegroundColor White
    Write-Host "   Key Size: $KeySize bits" -ForegroundColor White
}

# Main execution
try {
    # Generate certificate
    $certificate = New-AppRegistrationCertificate
    
    # Export certificate files
    $certInfo = Export-CertificateFiles -Certificate $certificate
    
    # Generate configuration
    $config = New-CertificateConfiguration -CertInfo $certInfo
    
    # Generate update script
    $updateScript = New-UpdateScript -CertInfo $certInfo
    
    # Show security instructions
    Show-SecurityInstructions -CertInfo $certInfo -Config $config
    
    Write-Host "`n🎉 Certificate generation completed successfully!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Next steps:" -ForegroundColor Cyan
    Write-Host "1. Upload the .cer file to your Azure AD app registration" -ForegroundColor White
    Write-Host "2. Test the certificate authentication" -ForegroundColor White
    Write-Host "3. Update your deployment scripts with the certificate thumbprint" -ForegroundColor White
    Write-Host "4. Securely store the PFX file and password" -ForegroundColor White
}
catch {
    Write-Error "❌ Certificate generation failed: $_"
    exit 1
}
