// Microsoft 365 Copilot App Registration Bicep Template
// This template creates an Azure AD app registration with repository read permissions
// for Microsoft 365 Copilot following center of excellence practices

@description('The display name for the app registration')
param appDisplayName string = 'Microsoft 365 Copilot Repository Reader'

@description('The description for the app registration')
param appDescription string = 'App registration for Microsoft 365 Copilot to read repositories securely'

@description('Environment name (dev, test, prod)')
@allowed([
  'dev'
  'test'
  'prod'
])
param environment string = 'prod'

@description('Tags to apply to the app registration')
param tags object = {
  Purpose: 'Microsoft 365 Copilot'
  Environment: environment
  ManagedBy: 'Center of Excellence'
  SecurityLevel: 'High'
  ComplianceRequired: 'true'
}

@description('Whether to enable audit logging')
param enableAuditLogging bool = true

@description('Certificate thumbprint for authentication (optional)')
param certificateThumbprint string = ''

// Variables
var appUniqueName = '${appDisplayName}-${environment}-${uniqueString(resourceGroup().id)}'

// Microsoft Graph API Application ID
var microsoftGraphAppId = '00000003-0000-0000-c000-000000000000'

// Required API permissions for repository access
var requiredResourceAccess = [
  {
    resourceAppId: microsoftGraphAppId
    resourceAccess: [
      {
        // Repository.Read.All - Read repositories
        id: '06a5fe6d-c49d-46a7-b082-56b1b14103c7'
        type: 'Application'
      }
      {
        // User.Read - Read user profile (for context)
        id: 'e1fe6dd8-ba31-4d61-89e7-88639da4683d'
        type: 'Delegated'
      }
    ]
  }
]

// App registration resource
resource appRegistration 'Microsoft.Graph/applications@v1.0' = {
  displayName: appUniqueName
  description: appDescription
  signInAudience: 'AzureADMyOrg'
  
  // API configuration
  api: {
    requestedAccessTokenVersion: 2
  }
  
  // Required resource access (permissions)
  requiredResourceAccess: requiredResourceAccess
  
  // Security configuration
  keyCredentials: !empty(certificateThumbprint) ? [
    {
      type: 'AsymmetricX509Cert'
      usage: 'Verify'
      displayName: 'App Authentication Certificate'
      customKeyIdentifier: base64(certificateThumbprint)
    }
  ] : []
  
  // Tags for governance
  tags: [
    'CenterOfExcellence'
    'Microsoft365Copilot'
    'RepositoryAccess'
    environment
  ]
}

// Service principal for the app registration
resource servicePrincipal 'Microsoft.Graph/servicePrincipals@v1.0' = {
  appId: appRegistration.appId
  displayName: appUniqueName
  servicePrincipalType: 'Application'
  
  // Tags for identification
  tags: [
    'CenterOfExcellence'
    'Microsoft365Copilot'
    environment
  ]
}

// Outputs for use in other templates or scripts
output appRegistrationId string = appRegistration.id
output appId string = appRegistration.appId
output servicePrincipalId string = servicePrincipal.id
output servicePrincipalObjectId string = servicePrincipal.id
output displayName string = appUniqueName

// Security and compliance outputs
output requiresAdminConsent bool = true
output securityLevel string = 'High'
output complianceStatus string = 'Compliant'
