<!-- Use this file to provide workspace-specific custom instructions to Copilot. For more details, visit https://code.visualstudio.com/docs/copilot/copilot-customization#_use-a-githubcopilotinstructionsmd-file -->

# Microsoft 365 Copilot App Registration Project Instructions

## Project Context
This is a Microsoft 365 Copilot app registration project focused on creating secure Azure AD/Entra ID app registrations that enable Microsoft Copilot for Microsoft 365 to read repositories following center of excellence practices.

## Code Generation Guidelines

### PowerShell Scripts
- Use PowerShell 7+ syntax and features
- Include comprehensive error handling with try-catch blocks
- Add parameter validation and mandatory parameters where appropriate
- Include Write-Verbose statements for debugging
- Follow PowerShell best practices for naming conventions
- Include comment-based help for all functions

### Bicep Templates
- Use latest Bicep syntax and features
- Include proper parameter validation
- Add descriptive comments for complex logic
- Use meaningful resource names with consistent naming conventions
- Include outputs for important resource properties
- Follow Azure Well-Architected Framework principles

### Security Considerations
- Always implement principle of least privilege
- Use certificate-based authentication when possible
- Include audit logging and monitoring
- Validate all inputs and sanitize outputs
- Follow Microsoft security baselines

### Documentation
- Write clear, concise documentation
- Include code examples and use cases
- Provide troubleshooting guidance
- Document all prerequisites and dependencies
- Include security considerations for each component

## Azure AD/Entra ID App Registration Best Practices
- Use descriptive app names that indicate purpose
- Configure only necessary API permissions
- Enable audit logging
- Use managed identities where possible
- Implement conditional access policies
- Regular review and rotation of credentials
