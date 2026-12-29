#Requires -Version 5.1
<#
.SYNOPSIS
  Intune Toolkit - CSV-driven user onboarding and offboarding helpers.

.DESCRIPTION
  This module has two layers:

  1. Offline helpers that validate request CSVs and build an execution plan.
     They do not call Microsoft Graph.
  2. Tenant-facing functions that call documented Microsoft Graph PowerShell
     cmdlets and the v1.0 device-management REST actions.
     They require an existing Connect-MgGraph session.

  The live functions are deliberately conservative:
    - no user or device deletion
    - no automated group or license stripping during the first offboarding pass
    - no passwords stored in the request CSV or the audit report
    - every write row is gated by ShouldProcess and the scripts default to a plan
#>

Set-StrictMode -Version Latest

$script:RequestFields = @(
    'Action'
    'UserPrincipalName'
    'DisplayName'
    'GivenName'
    'Surname'
    'MailNickname'
    'JobTitle'
    'Department'
    'OfficeLocation'
    'UsageLocation'
    'LicenseSkuPartNumber'
    'GroupIds'
    'DeviceSerial'
    'DeviceAction'
    'RemoveLicenseSkuPartNumbers'
    'RemoveGroupIds'
)

function Get-IntuneRequestValue {
    param(
        [Parameter(Mandatory = $true)] $Row,
        [Parameter(Mandatory = $true)] [string] $Name
    )

    $property = $Row.PSObject.Properties[$Name]
    if ($null -eq $property -or $null -eq $property.Value) { return '' }
    return ([string]$property.Value).Trim()
}

function Get-IntuneObjectValue {
    param(
        $Object,
        [Parameter(Mandatory = $true)] [string] $Name
    )

    if ($null -eq $Object) { return $null }
    $property = $Object.PSObject.Properties[$Name]
    if ($null -eq $property) { return $null }
    return $property.Value
}

function ConvertTo-IntuneList {
    param([string] $Value)

    if ([string]::IsNullOrWhiteSpace($Value)) { return @() }
    $items = @(
        $Value -split ';' |
            ForEach-Object { $_.Trim() } |
            Where-Object { $_ -ne '' }
    )
    return @($items | Select-Object -Unique)
}

function Test-IntuneGuid {
    param([string] $Value)

    $parsed = [guid]::Empty
    return [guid]::TryParse($Value, [ref]$parsed)
}

function Get-IntuneToolkitGraphScope {
    <#
    .SYNOPSIS
      Return the delegated Microsoft Graph scopes used by the scripts.
    .DESCRIPTION
      The list follows the operations in this repository. The signed-in admin
      still needs an Entra role that permits each operation.
    #>
    [CmdletBinding()]
    param()

    return @(
        'User.ReadWrite.All'
        'User.RevokeSessions.All'
        'LicenseAssignment.ReadWrite.All'
        'GroupMember.ReadWrite.All'
        'Group.Read.All'
        'Organization.Read.All'
        'DeviceManagementManagedDevices.Read.All'
        'DeviceManagementManagedDevices.PrivilegedOperations.All'
    )
}

function Import-IntuneLifecycleRequest {
    <#
    .SYNOPSIS
      Read a lifecycle request CSV and normalise its columns.
    .DESCRIPTION
      The CSV is a single queue format. Action=Onboard rows use the onboarding
      columns. Action=Offboard rows use the offboarding columns.
      Blank optional columns are allowed. Values are trimmed.
    .EXAMPLE
      Import-IntuneLifecycleRequest -Path .\examples\onboarding.sample.csv
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)] [string] $Path
    )

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "Request file not found: $Path"
    }

    $rawRows = @(Import-Csv -LiteralPath $Path -Encoding UTF8)
    if ($rawRows.Count -eq 0) {
        throw "Request file has no data rows: $Path"
    }

    $result = New-Object System.Collections.ArrayList
    $rowNumber = 1
    foreach ($raw in $rawRows) {
        $rowNumber++

        $action = Get-IntuneRequestValue -Row $raw -Name 'Action'
        if ($action -ieq 'Onboard') { $action = 'Onboard' }
        elseif ($action -ieq 'Offboard') { $action = 'Offboard' }

        $deviceAction = Get-IntuneRequestValue -Row $raw -Name 'DeviceAction'
        if ($deviceAction -ieq 'None') { $deviceAction = 'None' }
        elseif ($deviceAction -ieq 'Retire') { $deviceAction = 'Retire' }
        elseif ($deviceAction -ieq 'Wipe') { $deviceAction = 'Wipe' }

        $groupIds = Get-IntuneRequestValue -Row $raw -Name 'GroupIds'
        $removeLicenseSkus = Get-IntuneRequestValue -Row $raw -Name 'RemoveLicenseSkuPartNumbers'
        $removeGroupIds = Get-IntuneRequestValue -Row $raw -Name 'RemoveGroupIds'

        [void]$result.Add([pscustomobject]@{
            RowNumber                  = $rowNumber
            Action                     = $action
            UserPrincipalName          = Get-IntuneRequestValue -Row $raw -Name 'UserPrincipalName'
            DisplayName                = Get-IntuneRequestValue -Row $raw -Name 'DisplayName'
            GivenName                  = Get-IntuneRequestValue -Row $raw -Name 'GivenName'
            Surname                    = Get-IntuneRequestValue -Row $raw -Name 'Surname'
            MailNickname               = Get-IntuneRequestValue -Row $raw -Name 'MailNickname'
            JobTitle                   = Get-IntuneRequestValue -Row $raw -Name 'JobTitle'
            Department                 = Get-IntuneRequestValue -Row $raw -Name 'Department'
            OfficeLocation             = Get-IntuneRequestValue -Row $raw -Name 'OfficeLocation'
            UsageLocation              = Get-IntuneRequestValue -Row $raw -Name 'UsageLocation'
            LicenseSkuPartNumber       = Get-IntuneRequestValue -Row $raw -Name 'LicenseSkuPartNumber'
            GroupIds                   = $groupIds
            GroupIdList                = @(ConvertTo-IntuneList -Value $groupIds)
            DeviceSerial               = Get-IntuneRequestValue -Row $raw -Name 'DeviceSerial'
            DeviceAction               = $deviceAction
            RemoveLicenseSkuPartNumbers = $removeLicenseSkus
            RemoveLicenseSkuList       = @(ConvertTo-IntuneList -Value $removeLicenseSkus)
            RemoveGroupIds             = $removeGroupIds
            RemoveGroupIdList          = @(ConvertTo-IntuneList -Value $removeGroupIds)
        })
    }

    return @($result)
}

function Test-IntuneLifecycleRequest {
    <#
    .SYNOPSIS
      Validate the rows for one action without calling Microsoft Graph.
    .DESCRIPTION
      Returns an object with Valid, Errors, Warnings, and the selected Rows.
      A request with one bad row is rejected before the live script connects.
    .EXAMPLE
      Test-IntuneLifecycleRequest -Path .\examples\onboarding.sample.csv -Action Onboard
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)] [string] $Path,
        [Parameter(Mandatory = $true)] [ValidateSet('Onboard', 'Offboard')] [string] $Action
    )

    $rows = @(Import-IntuneLifecycleRequest -Path $Path)
    $errors = New-Object System.Collections.ArrayList
    $warnings = New-Object System.Collections.ArrayList

    foreach ($row in $rows) {
        if ($row.Action -ne 'Onboard' -and $row.Action -ne 'Offboard') {
            [void]$errors.Add("Row $($row.RowNumber): Action must be Onboard or Offboard. Found '$($row.Action)'.")
        }
    }

    $selected = @($rows | Where-Object { $_.Action -eq $Action })
    if ($selected.Count -eq 0) {
        [void]$errors.Add("No $Action rows found in $Path.")
    }

    $seenOnboardUsers = @{}
    $seenOffboardDevices = @{}
    foreach ($row in $selected) {
        $prefix = "Row $($row.RowNumber)"
        $upn = $row.UserPrincipalName

        if ([string]::IsNullOrWhiteSpace($upn)) {
            [void]$errors.Add("$prefix`: UserPrincipalName is required.")
        }
        elseif ($upn -notmatch '^[^@\s]+@[^@\s]+\.[^@\s]+$') {
            [void]$errors.Add("$prefix`: UserPrincipalName '$upn' does not look like an email-style UPN.")
        }
        elseif ($Action -eq 'Onboard') {
            $key = $upn.ToLowerInvariant()
            if ($seenOnboardUsers.ContainsKey($key)) {
                [void]$errors.Add("$prefix`: duplicate UserPrincipalName '$upn' in the $Action rows.")
            }
            else {
                $seenOnboardUsers[$key] = $true
            }
        }
        else {
            $serialKey = if ([string]::IsNullOrWhiteSpace($row.DeviceSerial)) { '__none__' } else { $row.DeviceSerial.ToLowerInvariant() }
            $key = $upn.ToLowerInvariant() + '|' + $serialKey
            if ($seenOffboardDevices.ContainsKey($key)) {
                [void]$errors.Add("$prefix`: duplicate Offboard row for user '$upn' and device serial '$($row.DeviceSerial)'. Use one row per device serial.")
            }
            else {
                $seenOffboardDevices[$key] = $true
            }
        }

        if ($Action -eq 'Onboard') {
            foreach ($required in @('DisplayName', 'UsageLocation', 'LicenseSkuPartNumber')) {
                if ([string]::IsNullOrWhiteSpace($row.$required)) {
                    [void]$errors.Add("$prefix`: $required is required for an Onboard row.")
                }
            }

            if ($row.UsageLocation -notmatch '^[A-Za-z]{2}$') {
                [void]$errors.Add("$prefix`: UsageLocation must be a two-letter country/region code such as US or GB.")
            }

            if ($row.GroupIdList.Count -eq 0) {
                [void]$errors.Add("$prefix`: GroupIds must contain at least one security group ID for an Onboard row.")
            }

            foreach ($groupId in $row.GroupIdList) {
                if (-not (Test-IntuneGuid -Value $groupId)) {
                    [void]$errors.Add("$prefix`: GroupIds contains a value that is not a GUID: '$groupId'.")
                }
            }
        }
        else {
            if ([string]::IsNullOrWhiteSpace($row.DeviceAction)) {
                [void]$errors.Add("$prefix`: DeviceAction is required. Use None, Retire, or Wipe.")
            }
            elseif (@('None', 'Retire', 'Wipe') -notcontains $row.DeviceAction) {
                [void]$errors.Add("$prefix`: DeviceAction must be None, Retire, or Wipe. Found '$($row.DeviceAction)'.")
            }

            if (@('Retire', 'Wipe') -contains $row.DeviceAction -and [string]::IsNullOrWhiteSpace($row.DeviceSerial)) {
                [void]$errors.Add("$prefix`: DeviceSerial is required when DeviceAction is $($row.DeviceAction).")
            }

            if ($row.DeviceAction -eq 'None' -and -not [string]::IsNullOrWhiteSpace($row.DeviceSerial)) {
                [void]$warnings.Add("$prefix`: DeviceSerial is filled in but DeviceAction is None. No Intune device action will run.")
            }

            foreach ($groupId in $row.RemoveGroupIdList) {
                if (-not (Test-IntuneGuid -Value $groupId)) {
                    [void]$errors.Add("$prefix`: RemoveGroupIds contains a value that is not a GUID: '$groupId'.")
                }
            }
        }
    }

    return [pscustomobject]@{
        Path     = $Path
        Action   = $Action
        Valid    = ($errors.Count -eq 0)
        Errors   = @($errors)
        Warnings = @($warnings)
        Rows     = @($selected)
    }
}

function Add-IntunePlanStep {
    param(
        [Parameter(Mandatory = $true)] [AllowEmptyCollection()] [System.Collections.ArrayList] $Steps,
        [Parameter(Mandatory = $true)] [string] $Name,
        [Parameter(Mandatory = $true)] [string] $Detail
    )

    [void]$Steps.Add([pscustomobject]@{
        Order  = ($Steps.Count + 1)
        Step   = $Name
        Detail = $Detail
    })
}

function Get-IntuneLifecyclePlan {
    <#
    .SYNOPSIS
      Build a readable, offline plan for each request row.
    .DESCRIPTION
      The plan shows the order of operations and the guardrails. It does not
      prove that the tenant objects exist; the live scripts resolve those.
      For offboarding, Stage=Start blocks access and queues the device action.
      Stage=Complete removes the requested licenses and groups afterwards.
    .EXAMPLE
      Get-IntuneLifecyclePlan -Path .\examples\offboarding.sample.csv -Action Offboard -Stage Start
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)] [string] $Path,
        [Parameter(Mandatory = $true)] [ValidateSet('Onboard', 'Offboard')] [string] $Action,
        [ValidateSet('Start', 'Complete')] [string] $Stage
    )

    if ($Action -eq 'Onboard' -and -not [string]::IsNullOrWhiteSpace($Stage)) {
        throw 'Stage is only valid for an Offboard plan.'
    }
    if ($Action -eq 'Offboard' -and [string]::IsNullOrWhiteSpace($Stage)) {
        $Stage = 'Start'
    }

    $validation = Test-IntuneLifecycleRequest -Path $Path -Action $Action
    if (-not $validation.Valid) {
        throw ("Request validation failed:`n" + ($validation.Errors -join "`n"))
    }

    foreach ($row in $validation.Rows) {
        $steps = New-Object System.Collections.ArrayList
        $groupCount = $row.GroupIdList.Count

        if ($Action -eq 'Onboard') {
            Add-IntunePlanStep -Steps $steps -Name 'Resolve tenant objects' `
                -Detail "Find license SKU '$($row.LicenseSkuPartNumber)' and $groupCount static, non-role-assignable security group(s)."
            Add-IntunePlanStep -Steps $steps -Name 'Create or update Entra user' `
                -Detail "UPN $($row.UserPrincipalName). A temporary password is generated only if the user does not exist."
            Add-IntunePlanStep -Steps $steps -Name 'Assign Intune license' `
                -Detail "Assign the license that contains Intune. Skip if the SKU is already on the user."
            Add-IntunePlanStep -Steps $steps -Name 'Add Intune scope groups' `
                -Detail "Add direct membership in: $($row.GroupIds)."
            Add-IntunePlanStep -Steps $steps -Name 'Let Intune deliver' `
                -Detail 'Sign in on the prepared Autopilot device. Group-targeted apps, configuration, and compliance apply automatically.'
            Add-IntunePlanStep -Steps $steps -Name 'Verify' `
                -Detail 'Confirm enrollment, compliance, app delivery, license, and group membership before closing the request.'
        }
        elseif ($Stage -eq 'Start') {
            Add-IntunePlanStep -Steps $steps -Name 'Resolve user and device' `
                -Detail "Find $($row.UserPrincipalName). If a device action is set, match serial '$($row.DeviceSerial)' to that user's managed device."
            Add-IntunePlanStep -Steps $steps -Name 'Block sign-in' `
                -Detail 'Set accountEnabled to false in Microsoft Entra ID.'
            Add-IntunePlanStep -Steps $steps -Name 'Revoke sessions' `
                -Detail 'Revoke the user''s refresh tokens so existing sessions cannot renew.'
            if ($row.DeviceAction -eq 'None') {
                Add-IntunePlanStep -Steps $steps -Name 'Queue Intune device action' `
                    -Detail 'No device action requested. Continue to verification.'
            }
            else {
                Add-IntunePlanStep -Steps $steps -Name 'Queue Intune device action' `
                    -Detail "Queue $($row.DeviceAction) for serial $($row.DeviceSerial). Keep the user object and license in place for now."
            }
            Add-IntunePlanStep -Steps $steps -Name 'Verify action status' `
                -Detail 'Confirm the Intune action completed before removing licenses or group memberships.'
            Add-IntunePlanStep -Steps $steps -Name 'Prepare reclaim stage' `
                -Detail 'After verification, run Complete-IntuneOffboarding.ps1 with -ConfirmDeviceActionComplete when a device action was used.'
        }
        else {
            Add-IntunePlanStep -Steps $steps -Name 'Confirm account is blocked' `
                -Detail 'The live script refuses to reclaim anything while accountEnabled is still true.'
            if ($row.DeviceAction -eq 'None') {
                Add-IntunePlanStep -Steps $steps -Name 'Device action check' `
                    -Detail 'No device action was requested. No confirmation flag is needed.'
            }
            else {
                Add-IntunePlanStep -Steps $steps -Name 'Device action check' `
                    -Detail "The live script requires -ConfirmDeviceActionComplete after you verify the $($row.DeviceAction) action for serial $($row.DeviceSerial)."
            }
            if ($row.RemoveLicenseSkuList.Count -eq 0) {
                Add-IntunePlanStep -Steps $steps -Name 'Remove direct licenses' `
                    -Detail 'No license SKU part numbers were listed.'
            }
            else {
                Add-IntunePlanStep -Steps $steps -Name 'Remove direct licenses' `
                    -Detail "Remove: $($row.RemoveLicenseSkuPartNumbers)."
            }
            if ($row.RemoveGroupIdList.Count -eq 0) {
                Add-IntunePlanStep -Steps $steps -Name 'Remove group memberships' `
                    -Detail 'No group IDs were listed.'
            }
            else {
                Add-IntunePlanStep -Steps $steps -Name 'Remove group memberships' `
                    -Detail "Remove direct membership from: $($row.RemoveGroupIds)."
            }
            Add-IntunePlanStep -Steps $steps -Name 'Leave the record intact' `
                -Detail 'Do not delete the Entra user or the Intune device record yet. Delete stale records only after the checks in the validation checklist.'
        }

        [pscustomobject]@{
            RowNumber         = $row.RowNumber
            UserPrincipalName = $row.UserPrincipalName
            Action            = $Action
            Stage             = $Stage
            Steps             = @($steps)
        }
    }
}

function Resolve-IntuneLicenseSku {
    param(
        [Parameter(Mandatory = $true)] [string] $PartNumber,
        [switch] $AllowDisabled
    )

    $skus = @(Get-MgSubscribedSku -All -ErrorAction Stop)
    $matchedSkus = @($skus | Where-Object { $_.SkuPartNumber -eq $PartNumber })
    if ($matchedSkus.Count -eq 0) {
        throw "License SKU '$PartNumber' was not found in this tenant. Run Get-MgSubscribedSku -All to check the SkuPartNumber."
    }

    $enabled = @($matchedSkus | Where-Object { $_.CapabilityStatus -eq 'Enabled' })
    if ($enabled.Count -eq 0) {
        if ($AllowDisabled) { return $matchedSkus[0] }
        throw "License SKU '$PartNumber' exists but is not enabled. An Intune license must be assigned before the user can enroll."
    }

    return $enabled[0]
}

function Get-IntuneUserAlias {
    param([string] $UserPrincipalName)

    if ([string]::IsNullOrWhiteSpace($UserPrincipalName)) { return '' }
    return ($UserPrincipalName -split '@')[0]
}

function Get-IntuneUserIfPresent {
    param(
        [Parameter(Mandatory = $true)] [string] $UserPrincipalName
    )

    $properties = @(
        'Id'
        'DisplayName'
        'GivenName'
        'Surname'
        'UserPrincipalName'
        'MailNickname'
        'AccountEnabled'
        'UsageLocation'
        'JobTitle'
        'Department'
        'OfficeLocation'
        'AssignedLicenses'
    )
    try {
        return Get-MgUser -UserId $UserPrincipalName -Property $properties -ErrorAction Stop
    }
    catch {
        $message = $_.Exception.Message
        if ($message -match 'ResourceNotFound|Request_ResourceNotFound|not found|does not exist') {
            return $null
        }
        throw
    }
}

function Get-IntuneUserMembershipId {
    param(
        [Parameter(Mandatory = $true)] [string] $UserId
    )

    $memberships = @(Get-MgUserMemberOf -UserId $UserId -All -ErrorAction Stop)
    return @($memberships | ForEach-Object { [string](Get-IntuneObjectValue -Object $_ -Name 'Id') } | Where-Object { $_ -ne '' })
}

function Resolve-IntuneSecurityGroup {
    param(
        [Parameter(Mandatory = $true)] [string] $GroupId
    )

    $group = Get-MgGroup -GroupId $GroupId -Property 'Id,DisplayName,SecurityEnabled,MembershipRule,IsAssignableToRole' -ErrorAction Stop
    if ((Get-IntuneObjectValue -Object $group -Name 'SecurityEnabled') -ne $true) {
        throw "Group '$GroupId' is not security-enabled. Intune requires security-enabled Microsoft Entra groups."
    }
    if ((Get-IntuneObjectValue -Object $group -Name 'IsAssignableToRole') -eq $true) {
        throw "Group '$GroupId' is role-assignable. This toolkit does not add users to privileged role groups."
    }

    $membershipRule = Get-IntuneObjectValue -Object $group -Name 'MembershipRule'
    if (-not [string]::IsNullOrWhiteSpace([string]$membershipRule)) {
        throw "Group '$GroupId' uses dynamic membership. Remove a dynamic group from GroupIds and use a static security group."
    }

    return $group
}

function Get-IntuneManagedDeviceForUser {
    param(
        [Parameter(Mandatory = $true)] [string] $UserPrincipalName,
        [Parameter(Mandatory = $true)] [string] $SerialNumber
    )

    $escapedUpn = $UserPrincipalName.Replace("'", "''")
    $devices = @(Get-MgDeviceManagementManagedDevice -Filter "userPrincipalName eq '$escapedUpn'" -All -ErrorAction Stop)
    $matchedDevices = @(
        $devices | Where-Object {
            ([string](Get-IntuneObjectValue -Object $_ -Name 'SerialNumber')) -ieq $SerialNumber
        }
    )

    if ($matchedDevices.Count -eq 0) {
        throw "No Intune-managed device with serial '$SerialNumber' is assigned in the device record to '$UserPrincipalName'."
    }
    if ($matchedDevices.Count -gt 1) {
        throw "More than one Intune-managed device matched serial '$SerialNumber' and user '$UserPrincipalName'. Resolve the duplicate before running a device action."
    }

    return $matchedDevices[0]
}

function Add-IntunePlannedChange {
    param(
        [Parameter(Mandatory = $true)] [AllowEmptyCollection()] [System.Collections.ArrayList] $List,
        [Parameter(Mandatory = $true)] [string] $Message
    )
    [void]$List.Add($Message)
}

function Invoke-IntuneOnboarding {
    <#
    .SYNOPSIS
      Create/update users, assign a direct Intune license, and add group memberships.
    .DESCRIPTION
      The caller must already be connected with the scopes from
      Get-IntuneToolkitGraphScope. Intune policy and app assignments are not
      created here; they follow the groups named in the request.
    .PARAMETER RequestPath
      Lifecycle request CSV. Rows with Action=Onboard are processed.
    .PARAMETER EnableExistingAccount
      Re-enable an existing disabled account. Off by default.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'The generated temporary password must be shown interactively and must not enter the audit pipeline.')]
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    param(
        [Parameter(Mandatory = $true)] [string] $RequestPath,
        [switch] $EnableExistingAccount
    )

    $validation = Test-IntuneLifecycleRequest -Path $RequestPath -Action Onboard
    if (-not $validation.Valid) {
        throw ("Request validation failed:`n" + ($validation.Errors -join "`n"))
    }

    $skuCache = @{}
    $groupCache = @{}
    $results = New-Object System.Collections.ArrayList

    foreach ($row in $validation.Rows) {
        $result = [pscustomobject]@{
            Timestamp         = (Get-Date).ToUniversalTime().ToString('o')
            Action            = 'Onboard'
            UserPrincipalName = $row.UserPrincipalName
            Status            = 'Pending'
            Changes           = @()
            Warnings          = @()
            Error             = ''
        }
        $changes = New-Object System.Collections.ArrayList
        $warnings = New-Object System.Collections.ArrayList

        try {
            if (-not $skuCache.ContainsKey($row.LicenseSkuPartNumber)) {
                $skuCache[$row.LicenseSkuPartNumber] = Resolve-IntuneLicenseSku -PartNumber $row.LicenseSkuPartNumber
            }
            $sku = $skuCache[$row.LicenseSkuPartNumber]

            $groups = @()
            foreach ($groupId in $row.GroupIdList) {
                if (-not $groupCache.ContainsKey($groupId)) {
                    $groupCache[$groupId] = Resolve-IntuneSecurityGroup -GroupId $groupId
                }
                $groups += $groupCache[$groupId]
            }

            $user = Get-IntuneUserIfPresent -UserPrincipalName $row.UserPrincipalName
            $exists = ($null -ne $user)

            if ($exists -and $user.AccountEnabled -ne $true -and -not $EnableExistingAccount) {
                throw "User exists but is disabled. Re-enable it deliberately with -EnableExistingAccount, or fix the identity first."
            }

            $planned = New-Object System.Collections.ArrayList
            if ($exists) {
                Add-IntunePlannedChange -List $planned -Message "Update Entra user attributes for $($row.UserPrincipalName)."
                if ($user.AccountEnabled -ne $true) {
                    Add-IntunePlannedChange -List $planned -Message 'Re-enable the disabled account.'
                }
                $hasLicense = @($user.AssignedLicenses | Where-Object { $_.SkuId -eq $sku.SkuId }).Count -gt 0
                if (-not $hasLicense) {
                    Add-IntunePlannedChange -List $planned -Message "Assign license $($row.LicenseSkuPartNumber)."
                }
                $currentGroupIds = @(Get-IntuneUserMembershipId -UserId $user.Id)
            }
            else {
                Add-IntunePlannedChange -List $planned -Message "Create Entra user $($row.UserPrincipalName)."
                Add-IntunePlannedChange -List $planned -Message "Assign license $($row.LicenseSkuPartNumber)."
                $currentGroupIds = @()
                $hasLicense = $false
            }

            foreach ($group in $groups) {
                if ($currentGroupIds -notcontains [string]$group.Id) {
                    Add-IntunePlannedChange -List $planned -Message "Add membership in group '$($group.DisplayName)' ($($group.Id))."
                }
            }
            if ($planned.Count -eq 0) {
                Add-IntunePlannedChange -List $planned -Message 'No changes needed.'
            }

            if (-not $PSCmdlet.ShouldProcess($row.UserPrincipalName, "Onboard user and apply $($planned.Count) planned change(s)")) {
                $result.Status = if ($WhatIfPreference) { 'WhatIf' } else { 'Skipped' }
                $result.Changes = @($planned)
                $result.Warnings = @($warnings)
                [void]$results.Add($result)
                continue
            }

            if ($exists) {
                $update = @{}
                if (-not [string]::IsNullOrWhiteSpace($row.DisplayName) -and $row.DisplayName -ne [string]$user.DisplayName) {
                    $update['displayName'] = $row.DisplayName
                }
                if (-not [string]::IsNullOrWhiteSpace($row.GivenName) -and $row.GivenName -ne [string]$user.GivenName) {
                    $update['givenName'] = $row.GivenName
                }
                if (-not [string]::IsNullOrWhiteSpace($row.Surname) -and $row.Surname -ne [string]$user.Surname) {
                    $update['surname'] = $row.Surname
                }
                if (-not [string]::IsNullOrWhiteSpace($row.JobTitle) -and $row.JobTitle -ne [string]$user.JobTitle) {
                    $update['jobTitle'] = $row.JobTitle
                }
                if (-not [string]::IsNullOrWhiteSpace($row.Department) -and $row.Department -ne [string]$user.Department) {
                    $update['department'] = $row.Department
                }
                if (-not [string]::IsNullOrWhiteSpace($row.OfficeLocation) -and $row.OfficeLocation -ne [string]$user.OfficeLocation) {
                    $update['officeLocation'] = $row.OfficeLocation
                }
                $usage = $row.UsageLocation.ToUpperInvariant()
                if ($usage -ne [string]$user.UsageLocation) {
                    $update['usageLocation'] = $usage
                }
                if ($user.AccountEnabled -ne $true -and $EnableExistingAccount) {
                    $update['accountEnabled'] = $true
                }

                if ($update.Count -gt 0) {
                    $null = Update-MgUser -UserId $user.Id -BodyParameter $update -Confirm:$false -ErrorAction Stop
                    Add-IntunePlannedChange -List $changes -Message "Updated user fields: $((@($update.Keys) | Sort-Object) -join ', ')."
                }
            }
            else {
                $mailNickname = $row.MailNickname
                if ([string]::IsNullOrWhiteSpace($mailNickname)) {
                    $mailNickname = Get-IntuneUserAlias -UserPrincipalName $row.UserPrincipalName
                }
                $temporaryPassword = ([guid]::NewGuid().ToString('N') + '!Aa1')
                $newUser = @{
                    AccountEnabled    = $true
                    DisplayName       = $row.DisplayName
                    MailNickname      = $mailNickname
                    UserPrincipalName = $row.UserPrincipalName
                    UsageLocation     = $row.UsageLocation.ToUpperInvariant()
                    PasswordProfile   = @{
                        Password                      = $temporaryPassword
                        ForceChangePasswordNextSignIn = $true
                    }
                }
                if (-not [string]::IsNullOrWhiteSpace($row.GivenName)) { $newUser['GivenName'] = $row.GivenName }
                if (-not [string]::IsNullOrWhiteSpace($row.Surname)) { $newUser['Surname'] = $row.Surname }
                if (-not [string]::IsNullOrWhiteSpace($row.JobTitle)) { $newUser['JobTitle'] = $row.JobTitle }
                if (-not [string]::IsNullOrWhiteSpace($row.Department)) { $newUser['Department'] = $row.Department }
                if (-not [string]::IsNullOrWhiteSpace($row.OfficeLocation)) { $newUser['OfficeLocation'] = $row.OfficeLocation }

                $user = New-MgUser @newUser -Confirm:$false -ErrorAction Stop
                if ($null -eq $user -or [string]::IsNullOrWhiteSpace([string]$user.Id)) {
                    $user = Get-IntuneUserIfPresent -UserPrincipalName $row.UserPrincipalName
                }
                if ($null -eq $user) {
                    throw 'User creation returned no user object. Check the tenant before retrying.'
                }
                Add-IntunePlannedChange -List $changes -Message 'Created user. Temporary password was shown once in the console and is not stored in this report.'
                Write-Host "Temporary password for $($row.UserPrincipalName): $temporaryPassword" -ForegroundColor Yellow
            }

            if (-not $hasLicense) {
                $licenseBody = @{
                    addLicenses    = @(@{ skuId = [string]$sku.SkuId; disabledPlans = @() })
                    removeLicenses = @()
                }
                $null = Set-MgUserLicense -UserId $user.Id -BodyParameter $licenseBody -Confirm:$false -ErrorAction Stop
                Add-IntunePlannedChange -List $changes -Message "Assigned license $($row.LicenseSkuPartNumber)."
            }

            foreach ($group in $groups) {
                if ($currentGroupIds -notcontains [string]$group.Id) {
                    $null = New-MgGroupMember -GroupId $group.Id -DirectoryObjectId $user.Id -Confirm:$false -ErrorAction Stop
                    Add-IntunePlannedChange -List $changes -Message "Added to group '$($group.DisplayName)' ($($group.Id))."
                }
            }

            $result.Status = 'Succeeded'
            $result.Changes = @($changes)
            if ($changes.Count -eq 0) {
                $result.Changes = @('No changes needed.')
            }
            $result.Warnings = @($warnings)
        }
        catch {
            $result.Status = 'Failed'
            $result.Error = $_.Exception.Message
            $result.Changes = @($changes)
            $result.Warnings = @($warnings)
        }

        [void]$results.Add($result)
    }

    return @($results)
}

function Start-IntuneOffboarding {
    <#
    .SYNOPSIS
      Block sign-in, revoke sessions, and queue an Intune retire or wipe action.
    .DESCRIPTION
      This is stage one of offboarding. It intentionally leaves licenses and
      group memberships in place, and it never deletes a user or device record.
      Run Complete-IntuneOffboarding after the Intune action is confirmed.
    .PARAMETER RequestPath
      Lifecycle request CSV. Rows with Action=Offboard are processed.
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    param(
        [Parameter(Mandatory = $true)] [string] $RequestPath
    )

    $validation = Test-IntuneLifecycleRequest -Path $RequestPath -Action Offboard
    if (-not $validation.Valid) {
        throw ("Request validation failed:`n" + ($validation.Errors -join "`n"))
    }

    $results = New-Object System.Collections.ArrayList

    foreach ($row in $validation.Rows) {
        $result = [pscustomobject]@{
            Timestamp         = (Get-Date).ToUniversalTime().ToString('o')
            Action            = 'Offboard-Start'
            UserPrincipalName = $row.UserPrincipalName
            Status            = 'Pending'
            Changes           = @()
            Warnings          = @()
            Error             = ''
        }
        $changes = New-Object System.Collections.ArrayList
        $warnings = New-Object System.Collections.ArrayList

        try {
            $user = Get-IntuneUserIfPresent -UserPrincipalName $row.UserPrincipalName
            if ($null -eq $user) {
                throw "User '$($row.UserPrincipalName)' was not found in Microsoft Entra ID."
            }

            $device = $null
            if ($row.DeviceAction -ne 'None') {
                $device = Get-IntuneManagedDeviceForUser -UserPrincipalName $row.UserPrincipalName -SerialNumber $row.DeviceSerial
                $ownerType = [string](Get-IntuneObjectValue -Object $device -Name 'managedDeviceOwnerType')
                if ($row.DeviceAction -eq 'Wipe' -and $ownerType -ieq 'personal') {
                    [void]$warnings.Add("The matched device is marked personal. Wipe erases the whole device; Retire removes only company data. Confirm this is intended.")
                }
                if ($row.DeviceAction -eq 'Retire' -and $ownerType -ieq 'company') {
                    [void]$warnings.Add('The matched device is marked company-owned. Confirm Retire is enough before the device is reused or resold.')
                }
            }

            $planned = New-Object System.Collections.ArrayList
            if ($user.AccountEnabled -eq $true) {
                Add-IntunePlannedChange -List $planned -Message 'Block sign-in (accountEnabled=false).'
            }
            else {
                Add-IntunePlannedChange -List $planned -Message 'Account is already blocked.'
            }
            Add-IntunePlannedChange -List $planned -Message 'Revoke active sign-in sessions.'
            if ($row.DeviceAction -ne 'None') {
                Add-IntunePlannedChange -List $planned -Message "Queue Intune $($row.DeviceAction) for serial '$($row.DeviceSerial)'."
            }
            else {
                Add-IntunePlannedChange -List $planned -Message 'No Intune device action requested.'
            }

            if (-not $PSCmdlet.ShouldProcess($row.UserPrincipalName, "Start offboarding and apply $($planned.Count) planned change(s)")) {
                $result.Status = if ($WhatIfPreference) { 'WhatIf' } else { 'Skipped' }
                $result.Changes = @($planned)
                $result.Warnings = @($warnings)
                [void]$results.Add($result)
                continue
            }

            if ($user.AccountEnabled -eq $true) {
                $null = Update-MgUser -UserId $user.Id -BodyParameter @{ accountEnabled = $false } -Confirm:$false -ErrorAction Stop
                Add-IntunePlannedChange -List $changes -Message 'Blocked sign-in.'
            }
            else {
                Add-IntunePlannedChange -List $changes -Message 'Account was already blocked.'
            }

            $null = Revoke-MgUserSignInSession -UserId $user.Id -Confirm:$false -ErrorAction Stop
            Add-IntunePlannedChange -List $changes -Message 'Revoked active sign-in sessions.'

            if ($row.DeviceAction -eq 'Retire') {
                $null = Invoke-MgRetireDeviceManagementManagedDevice -ManagedDeviceId $device.Id -Confirm:$false -ErrorAction Stop
                Add-IntunePlannedChange -List $changes -Message "Queued Retire for serial '$($row.DeviceSerial)' (managed device $($device.Id))."
            }
            elseif ($row.DeviceAction -eq 'Wipe') {
                $uri = "https://graph.microsoft.com/v1.0/deviceManagement/managedDevices/$($device.Id)/wipe"
                $body = @{
                    keepEnrollmentData = $false
                    keepUserData       = $false
                }
                Invoke-MgGraphRequest -Method POST -Uri $uri -Body $body -ErrorAction Stop | Out-Null
                Add-IntunePlannedChange -List $changes -Message "Queued Wipe for serial '$($row.DeviceSerial)' (managed device $($device.Id))."
            }

            if ($row.DeviceAction -ne 'None') {
                [void]$warnings.Add('Verify the Intune device action before removing licenses or group memberships.')
            }
            $result.Status = 'Succeeded'
            $result.Changes = @($changes)
            $result.Warnings = @($warnings)
        }
        catch {
            $result.Status = 'Failed'
            $result.Error = $_.Exception.Message
            $result.Changes = @($changes)
            $result.Warnings = @($warnings)
        }

        [void]$results.Add($result)
    }

    return @($results)
}

function Complete-IntuneOffboarding {
    <#
    .SYNOPSIS
      Remove requested direct licenses and security group memberships after offboarding containment.
    .DESCRIPTION
      This is stage two. It refuses to reclaim anything while the user account is
      still enabled. If the request used Retire or Wipe, the caller must pass
      -ConfirmDeviceActionComplete after verifying the Intune action.
      It never deletes the user or the Intune device record.
    .PARAMETER RequestPath
      Lifecycle request CSV. Rows with Action=Offboard are processed.
    .PARAMETER ConfirmDeviceActionComplete
      Confirms that the Intune Retire/Wipe action for each relevant row finished.
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    param(
        [Parameter(Mandatory = $true)] [string] $RequestPath,
        [switch] $ConfirmDeviceActionComplete
    )

    $validation = Test-IntuneLifecycleRequest -Path $RequestPath -Action Offboard
    if (-not $validation.Valid) {
        throw ("Request validation failed:`n" + ($validation.Errors -join "`n"))
    }

    $skuCache = @{}
    $groupCache = @{}
    $results = New-Object System.Collections.ArrayList

    foreach ($row in $validation.Rows) {
        $result = [pscustomobject]@{
            Timestamp         = (Get-Date).ToUniversalTime().ToString('o')
            Action            = 'Offboard-Complete'
            UserPrincipalName = $row.UserPrincipalName
            Status            = 'Pending'
            Changes           = @()
            Warnings          = @()
            Error             = ''
        }
        $changes = New-Object System.Collections.ArrayList
        $warnings = New-Object System.Collections.ArrayList

        try {
            $user = Get-IntuneUserIfPresent -UserPrincipalName $row.UserPrincipalName
            if ($null -eq $user) {
                throw "User '$($row.UserPrincipalName)' was not found in Microsoft Entra ID."
            }
            if ($user.AccountEnabled -ne $false) {
                throw 'The account is still enabled. Run Start-IntuneOffboarding.ps1 first and confirm sign-in is blocked.'
            }
            if ($row.DeviceAction -ne 'None' -and -not $ConfirmDeviceActionComplete) {
                throw "Device action '$($row.DeviceAction)' for serial '$($row.DeviceSerial)' has not been confirmed. Verify it in Intune, then rerun with -ConfirmDeviceActionComplete."
            }

            $memberships = @(Get-IntuneUserMembershipId -UserId $user.Id)
            $groupsToRemove = @()
            foreach ($groupId in $row.RemoveGroupIdList) {
                try {
                    if (-not $groupCache.ContainsKey($groupId)) {
                        $groupCache[$groupId] = Resolve-IntuneSecurityGroup -GroupId $groupId
                    }
                    $group = $groupCache[$groupId]
                    if ($memberships -contains [string]$group.Id) {
                        $groupsToRemove += $group
                    }
                }
                catch {
                    [void]$warnings.Add("Group '$groupId' will not be removed: $($_.Exception.Message)")
                }
            }

            $licensesToRemove = @()
            $assignedSkuIds = @($user.AssignedLicenses | ForEach-Object { [string]$_.SkuId })
            foreach ($partNumber in $row.RemoveLicenseSkuList) {
                try {
                    if (-not $skuCache.ContainsKey($partNumber)) {
                        $skuCache[$partNumber] = Resolve-IntuneLicenseSku -PartNumber $partNumber -AllowDisabled
                    }
                    $sku = $skuCache[$partNumber]
                    if ($assignedSkuIds -contains [string]$sku.SkuId) {
                        $licensesToRemove += [string]$sku.SkuId
                    }
                }
                catch {
                    [void]$warnings.Add("License '$partNumber' will not be removed: $($_.Exception.Message)")
                }
            }

            $planned = New-Object System.Collections.ArrayList
            if ($licensesToRemove.Count -eq 0) {
                Add-IntunePlannedChange -List $planned -Message 'No assigned direct license matched the request.'
            }
            else {
                Add-IntunePlannedChange -List $planned -Message "Remove direct license(s): $($row.RemoveLicenseSkuPartNumbers)."
            }
            if ($groupsToRemove.Count -eq 0) {
                Add-IntunePlannedChange -List $planned -Message 'No listed security group membership needs removal.'
            }
            else {
                Add-IntunePlannedChange -List $planned -Message "Remove membership from $(@($groupsToRemove | ForEach-Object { $_.DisplayName }) -join ', ')."
            }

            if (-not $PSCmdlet.ShouldProcess($row.UserPrincipalName, "Complete offboarding and remove $($licensesToRemove.Count) license(s) and $($groupsToRemove.Count) group membership(s)")) {
                $result.Status = if ($WhatIfPreference) { 'WhatIf' } else { 'Skipped' }
                $result.Changes = @($planned)
                $result.Warnings = @($warnings)
                [void]$results.Add($result)
                continue
            }

            if ($licensesToRemove.Count -gt 0) {
                $licenseBody = @{
                    addLicenses    = @()
                    removeLicenses = @($licensesToRemove)
                }
                $null = Set-MgUserLicense -UserId $user.Id -BodyParameter $licenseBody -Confirm:$false -ErrorAction Stop
                Add-IntunePlannedChange -List $changes -Message "Removed direct license(s): $($row.RemoveLicenseSkuPartNumbers)."
            }

            foreach ($group in $groupsToRemove) {
                $null = Remove-MgGroupMemberDirectoryObjectByRef -GroupId $group.Id -DirectoryObjectId $user.Id -Confirm:$false -ErrorAction Stop
                Add-IntunePlannedChange -List $changes -Message "Removed membership from '$($group.DisplayName)' ($($group.Id))."
            }

            $result.Status = 'Succeeded'
            $result.Changes = @($changes)
            $result.Warnings = @($warnings)
            if ($changes.Count -eq 0) {
                $result.Changes = @('No changes needed.')
            }
        }
        catch {
            $result.Status = 'Failed'
            $result.Error = $_.Exception.Message
            $result.Changes = @($changes)
            $result.Warnings = @($warnings)
        }

        [void]$results.Add($result)
    }

    return @($results)
}

Export-ModuleMember -Function @(
    'Get-IntuneToolkitGraphScope'
    'Import-IntuneLifecycleRequest'
    'Test-IntuneLifecycleRequest'
    'Get-IntuneLifecyclePlan'
    'Invoke-IntuneOnboarding'
    'Start-IntuneOffboarding'
    'Complete-IntuneOffboarding'
)
