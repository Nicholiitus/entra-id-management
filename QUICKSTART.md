# Quick Start Guide

## 🚀 Deploy Your Microsoft 365 Copilot App Registration in 5 Minutes

This quick start guide will get your app registration deployed and operational.

### Prerequisites Check ✅

Run the validation script first:
```powershell
.\scripts\validate-setup.ps1
```

### Step 1: Connect to Azure and Microsoft Graph 🔐

```powershell
# Connect to Azure
Connect-AzAccount

# Connect to Microsoft Graph
Connect-MgGraph -Scopes "Application.ReadWrite.All", "Directory.Read.All"
```

### Step 2: Deploy the App Registration 🚀

**For Development:**
```powershell
.\powershell\Deploy-AppRegistration.ps1 -Environment "dev"
```

**For Production:**
```powershell
.\powershell\Deploy-AppRegistration.ps1 -Environment "prod"
```

### Step 3: Grant Admin Consent 👤

1. Go to [Azure AD Admin Center](https://aad.portal.azure.com)
2. Navigate to **App registrations** → Your app
3. Click **API permissions**
4. Click **Grant admin consent for [Your Organization]**

### Step 4: Test the Deployment ✅

```powershell
# Replace with your actual App ID from deployment output
$appId = "your-app-id-here"

.\powershell\Test-AppRegistration.ps1 -AppId $appId -Environment "prod" -IncludePermissionTest -GenerateReport
```

### Step 5: Generate Certificates (Optional but Recommended) 🔐

```powershell
.\scripts\generate-certificates.ps1 -AppId $appId -Environment "prod"
```

## 🎯 What You Get

✅ **Secure app registration** with minimal required permissions  
✅ **Repository read access** for Microsoft 365 Copilot  
✅ **Certificate-based authentication** (optional)  
✅ **Comprehensive documentation** and troubleshooting  
✅ **Governance and compliance** framework  
✅ **Automated testing** and validation  

## 🔧 VS Code Tasks

Use VS Code's Command Palette (`Ctrl+Shift+P`) and type "Tasks: Run Task":

- **Validate Environment** - Check prerequisites
- **Deploy App Registration (Dev)** - Deploy to development
- **Deploy App Registration (Prod)** - Deploy to production
- **Test App Registration** - Validate deployment
- **Generate Certificates** - Create authentication certificates

## 📚 Next Steps

1. **Configure Microsoft 365 Copilot** to use your app registration
2. **Set up monitoring** and alerting
3. **Review security policies** in `governance/`
4. **Train your team** using the documentation in `docs/`

## 🆘 Need Help?

- **Setup Issues**: Check `docs/troubleshooting.md`
- **Security Questions**: Review `docs/security-considerations.md`
- **Policy Questions**: See `governance/security-policy.md`

## 🔒 Security Reminders

- Always use **production parameters** for production deployments
- **Grant admin consent** is required for the application to function
- **Certificate authentication** is recommended for production
- **Monitor and audit** all access regularly

---

**⚡ Pro Tip**: Use the integrated VS Code tasks for the best experience!
