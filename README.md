# Azure IAM Report

A PowerShell script to generate comprehensive Identity and Access Management (IAM) reports for Azure subscriptions.

## Prerequisites

- Azure PowerShell module
- Appropriate Azure permissions to read IAM configurations
- PowerShell 5.1 or later

## Installation

```powershell
Install-Module -Name Az -Force -AllowClobber
```

## Usage

```powershell
.\azure-iam-report.ps1 -SubscriptionId "your-subscription-id"
```

## Parameters

- `-SubscriptionId`: Target Azure subscription ID
- `-OutputPath`: Output directory for reports (optional)

## Output

The script generates reports including:
- User assignments
- Role definitions
- Group memberships
- Service principal permissions

## License

MIT License