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
