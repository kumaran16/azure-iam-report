# Install required modules if not present
# Install-Module -Name Az.Accounts, Az.Resources, Microsoft.Graph -Force

# Connect to Azure and Microsoft Graph
# Connect-AzAccount
# Connect-MgGraph -Scopes "Directory.Read.All"

# Get all subscriptions
$subscriptions = Get-AzSubscription #-SubscriptionId "xxxx-xxxx-xxxx-xxxx"

$reportData = @()

foreach ($subscription in $subscriptions) {
    Set-AzContext -SubscriptionId $subscription.Id | Out-Null
    Write-Host "Processing subscription: $($subscription.Name)"
    
    # Get all role assignments at subscription level and below
    $roleAssignments = Get-AzRoleAssignment -IncludeClassicAdministrators
    
    foreach ($assignment in $roleAssignments) {
        $objectId = $assignment.ObjectId
        $role = $assignment.RoleDefinitionName
        $type = $assignment.ObjectType
        
        # Determine the scope
        $scope = "Subscription"
        $scopeId = $assignment.Scope
        
        if ($assignment.Scope -match "/resourcegroups/") {
            $scope = "Resource Group"
        } elseif ($assignment.Scope -match "/providers/") {
            $scope = "Resource"
        }
        
        if ($type -eq "Group") {
            # Get group members from Entra ID
            try {
                $groupMembers = Get-MgGroupMember -GroupId $objectId -ErrorAction Stop
                
                foreach ($member in $groupMembers) {
                    $reportData += [PSCustomObject]@{
                        Subscription_Name = $subscription.Name
                        Role              = $role
                        Type              = $member.AdditionalProperties["@odata.type"] -replace '.*directoryObject', ''
                        DisplayName       = $member.AdditionalProperties["displayName"]
                        From_Group        = $assignment.DisplayName
                        Scope             = $scope
                        Scope_Id          = $scopeId
                    }
                }
            } catch {
                Write-Host "Warning: Could not retrieve members for group $($assignment.DisplayName): $_"
                # Still add the group itself if we can't get members
                $reportData += [PSCustomObject]@{
                    Subscription_Name = $subscription.Name
                    Role              = $role
                    Type              = $type
                    DisplayName       = $assignment.DisplayName
                    From_Group        = $null
                    Scope             = $scope
                    Scope_Id          = $scopeId
                }
            }
        } else {
            # Direct assignment (User, ServicePrincipal, etc.)
            $reportData += [PSCustomObject]@{
                Subscription_Name = $subscription.Name
                Role              = $role
                Type              = $type
                DisplayName       = $assignment.DisplayName
                From_Group        = $null
                Scope             = $scope
                Scope_Id          = $scopeId
            }
        }
    }
}

# Export to CSV
$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
Write-Host "Total records collected: $($reportData.Count)"

if ($reportData.Count -gt 0) {
    $csvPath = ".\iam-report_$timestamp.csv"
    $reportData | Export-Csv -Path $csvPath -NoTypeInformation
    Write-Host "Report exported to: $csvPath"
} else {
    Write-Host "Warning: No data collected. Check if you are connected to Azure and Microsoft Graph."
    Write-Host "Run: Connect-AzAccount and Connect-MgGraph -Scopes 'Directory.Read.All'"
}

# Optional: Convert CSV to Excel (requires ImportExcel module)
# Install-Module -Name ImportExcel -Force
# $reportData | Export-Excel -Path ".\iam-report.xlsx" -AutoSize