#Requires -Version 5.1
<#
.SYNOPSIS
  Start offboarding: block sign-in, revoke sessions, and queue an Intune device action.

.DESCRIPTION
  Stage one deliberately keeps licenses and group memberships in place. The
  user object must stay in Microsoft Entra ID until the Intune device action is
  complete; Microsoft's guidance says remote actions may fail after deleting
  the user. Run Complete-IntuneOffboarding.ps1 after verifying the action.

.PARAMETER RequestPath
  Path to the lifecycle request CSV.

.PARAMETER ReportPath
  Optional CSV path for the audit report. Parent folders are created.

.PARAMETER PlanOnly
  Validate and print the plan. Does not require Microsoft Graph PowerShell and
  does not connect to a tenant.

.EXAMPLE
  .\scripts\Start-IntuneOffboarding.ps1 -RequestPath .\examples\offboarding.sample.csv -PlanOnly

.EXAMPLE
  .\scripts\Start-IntuneOffboarding.ps1 -RequestPath .\requests\offboarding.csv -ReportPath .\reports\offboarding-start.csv
#>
[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
param(
    [Parameter(Mandatory = $true)] [string] $RequestPath,
    [string] $ReportPath,
    [switch] $PlanOnly
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Import-Module (Join-Path $PSScriptRoot '..\src\IntuneToolkit.psd1') -Force

function Write-PlanText {
    param([Parameter(Mandatory = $true)] $Plan)

    foreach ($row in $Plan) {
        Write-Output ("User: {0}" -f $row.UserPrincipalName)
        foreach ($step in $row.Steps) {
            Write-Output ("  {0}. {1}: {2}" -f $step.Order, $step.Step, $step.Detail)
        }
    }
}

function Write-AuditReport {
    param(
        [Parameter(Mandatory = $true)] $Results,
        [Parameter(Mandatory = $true)] [string] $Path
    )

    $parent = Split-Path -Parent $Path
    if (-not [string]::IsNullOrWhiteSpace($parent) -and -not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }

    $rows = foreach ($item in $Results) {
        [pscustomobject]@{
            Timestamp         = $item.Timestamp
            Action            = $item.Action
            UserPrincipalName = $item.UserPrincipalName
            Status            = $item.Status
            Changes           = (@($item.Changes) -join '; ')
            Warnings          = (@($item.Warnings) -join '; ')
            Error             = $item.Error
        }
    }
    $rows | Export-Csv -LiteralPath $Path -NoTypeInformation -Encoding UTF8 -Force
}

$validation = Test-IntuneLifecycleRequest -Path $RequestPath -Action Offboard
if (-not $validation.Valid) {
    Write-Output 'Validation failed:'
    $validation.Errors | ForEach-Object { Write-Output "  - $_" }
    exit 1
}

$plan = @(Get-IntuneLifecyclePlan -Path $RequestPath -Action Offboard -Stage Start)

if ($PlanOnly -or $WhatIfPreference) {
    Write-Output 'Offboarding start plan (no tenant changes):'
    Write-PlanText -Plan $plan
    $validation.Warnings | ForEach-Object { Write-Output "Warning: $_" }
    exit 0
}

if (-not (Get-Command -Name Connect-MgGraph -ErrorAction SilentlyContinue)) {
    Write-Output 'Microsoft Graph PowerShell is not installed.'
    Write-Output 'Install it with: Install-Module Microsoft.Graph -Scope CurrentUser'
    exit 1
}

Write-Output 'Connecting to Microsoft Graph...'
Connect-MgGraph -Scopes (Get-IntuneToolkitGraphScope) -NoWelcome | Out-Null

if (-not $PSCmdlet.ShouldProcess("$(@($validation.Rows).Count) Offboard row(s)", 'Block sign-in, revoke sessions, and queue Intune device actions')) {
    return
}

$results = @(Start-IntuneOffboarding -RequestPath $RequestPath -Confirm:$false)

if (-not [string]::IsNullOrWhiteSpace($ReportPath)) {
    Write-AuditReport -Results $results -Path $ReportPath
    Write-Output "Audit report: $ReportPath"
}

$results | Write-Output

$failed = @($results | Where-Object { $_.Status -eq 'Failed' })
Write-Output ("Rows: {0} | Succeeded: {1} | Failed: {2}" -f $results.Count, @($results | Where-Object { $_.Status -eq 'Succeeded' }).Count, $failed.Count)
if ($failed.Count -gt 0) { exit 1 }
exit 0
