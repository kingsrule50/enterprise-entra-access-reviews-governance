$Root      = "$HOME/enterprise-entra-access-reviews-governance"
$StatePath = Join-Path $Root 'private/lab-state.json'

function Get-LabState {
    if (Test-Path $StatePath) { Get-Content $StatePath -Raw | ConvertFrom-Json -AsHashtable }
    else { [ordered]@{ Users = [ordered]@{}; Groups = [ordered]@{}; App = @{}; Reviews = [ordered]@{} } }
}
function Save-LabState($State) {
    $State | ConvertTo-Json -Depth 6 | Set-Content $StatePath
}
function Add-LabMember([string]$GroupId, [string]$UserId) {
    New-MgGroupMemberByRef -GroupId $GroupId -BodyParameter @{
        '@odata.id' = "https://graph.microsoft.com/v1.0/directoryObjects/$UserId" }
}
function Export-LabMembership([string]$Path) {
    $s = Get-LabState
    $rows = foreach ($name in $s.Groups.Keys) {
        Get-MgGroupMember -GroupId $s.Groups[$name] -All | ForEach-Object {
            [pscustomobject]@{ Group = $name; GroupId = $s.Groups[$name]
                MemberId = $_.Id; Member = $_.AdditionalProperties.displayName } }
    }
    $rows | Sort-Object Group, Member | Export-Csv $Path
    $rows | Sort-Object Group, Member | Format-Table Group, Member -AutoSize
}
function Export-LabAppAssignments([string]$Path) {
    $s = Get-LabState
    $rows = Get-MgServicePrincipalAppRoleAssignedTo -ServicePrincipalId $s.App.SpId -All |
        Select-Object Id, PrincipalId, PrincipalDisplayName, AppRoleId
    $rows | Export-Csv $Path
    $rows | Format-Table PrincipalDisplayName, AppRoleId -AutoSize
}

function New-LabReview([string]$Name, [string]$ScopeQuery, [string]$ReviewerId) {
    $today = (Get-Date).ToUniversalTime()
    $params = @{
        displayName             = $Name
        descriptionForAdmins    = 'KRS-AR lab review (CHG0030001). Test objects only.'
        descriptionForReviewers = 'Monthly access certification. Justify every decision against the HR/contract record.'
        scope     = @{ '@odata.type' = '#microsoft.graph.accessReviewQueryScope'
                       query = $ScopeQuery; queryType = 'MicrosoftGraph' }
        reviewers = @(@{ query = "/users/$ReviewerId"; queryType = 'MicrosoftGraph' })
        settings  = @{
            instanceDurationInDays          = 3
            mailNotificationsEnabled        = $true
            reminderNotificationsEnabled    = $true
            justificationRequiredOnApproval = $true
            defaultDecisionEnabled          = $false   # = "No change" if reviewer doesn't respond
            autoApplyDecisionsEnabled       = $false
            recommendationsEnabled          = $false
            recurrence = @{
                pattern = @{ type = 'absoluteMonthly'; interval = 1; dayOfMonth = $today.Day }
                range   = @{ type = 'noEnd'; startDate = $today.ToString('yyyy-MM-dd') }
            }
        }
    }
    New-MgIdentityGovernanceAccessReviewDefinition -BodyParameter $params -ErrorAction Stop
}

function Get-LabCompletedInstance([string]$DefinitionId) {
    Get-MgIdentityGovernanceAccessReviewDefinitionInstance -AccessReviewScheduleDefinitionId $DefinitionId -All |
        Where-Object Status -in 'Completed','Applying','Applied' |
        Sort-Object StartDateTime -Descending | Select-Object -First 1
}
