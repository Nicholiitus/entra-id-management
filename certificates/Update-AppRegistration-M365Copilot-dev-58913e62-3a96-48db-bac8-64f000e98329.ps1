# Update App Registration with Certificate
# Generated: 08/04/2025 04:56:10
# App ID: 58913e62-3a96-48db-bac8-64f000e98329
# Environment: dev

# Import required modules
Import-Module Microsoft.Graph.Authentication
Import-Module Microsoft.Graph.Applications

# Authenticate to Microsoft Graph
Connect-MgGraph -Scopes "Application.ReadWrite.All"

# Load certificate
$cert = Get-Item "Cert:\CurrentUser\My\41BAABCA7DCEE7A049625D3201F38CE6356BA95E"

# Prepare key credential
$keyCredential = @{
    Type = "AsymmetricX509Cert"
    Usage = "Verify"
    DisplayName = "M365Copilot-dev-58913e62-3a96-48db-bac8-64f000e98329"
    CustomKeyIdentifier = [System.Convert]::ToBase64String($cert.GetCertHash())
    Key = [System.Convert]::ToBase64String($cert.RawData)
}

# Get app registration
$app = Get-MgApplication -Filter "appId eq '58913e62-3a96-48db-bac8-64f000e98329'"

if ($app) {
    # Update app registration with certificate
    $params = @{
        KeyCredentials = @($keyCredential)
    }
    
    Update-MgApplication -ApplicationId $app.Id -BodyParameter $params
    Write-Host "✅ App registration updated with certificate" -ForegroundColor Green
}
else {
    Write-Error "App registration not found: 58913e62-3a96-48db-bac8-64f000e98329"
}
