#Requires -Version 5.1
<#
.SYNOPSIS
  Complete offboarding by removing requested licenses and group memberships.

.DESCRIPTION
  Stage two refuses to reclaim anything while the account is still enabled. If
  the request used Retire or Wipe, pass -ConfirmDeviceActionComplete only after
  verifying that action in Intune. This script never deletes the Entra user or
  the Intune device record.

.PARAMETER RequestPath
  Path to the lifecycle request CSV.

.PARAMETER ReportPath
  Optional CSV path for the audit report. Parent folders are created.

.PARAMETER ConfirmDeviceActionComplete
  Confirms that the requested Intune Retire/Wipe action has completed.

.PARAMETER PlanOnly
  Validate and print the plan. Does not require Microsoft Graph PowerShell and
  does not connect to a tenant.

.EXAMPLE
  .\scripts\Complete-IntuneOffboarding.ps1 -RequestPath .\examples\offboarding.sample.csv -PlanOnly

.EXAMPLE
  .\scripts\Complete-IntuneOffboarding.ps1 -RequestPath .\requests\offboarding.csv -ConfirmDeviceActionComplete -ReportPath .\reports\offboarding-complete.csv
#>
[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
param(
    [Parameter(Mandatory = $true)] [string] $RequestPath,
    [string] $ReportPath,
    [switch] $ConfirmDeviceActionComplete,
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

$plan = @(Get-IntuneLifecyclePlan -Path $RequestPath -Action Offboard -Stage Complete)

if ($PlanOnly -or $WhatIfPreference) {
    Write-Output 'Offboarding completion plan (no tenant changes):'
    Write-PlanText -Plan $plan
    $validation.Warnings | ForEach-Object { Write-Output "Warning: $_" }
    $needsConfirmation = @($validation.Rows | Where-Object { $_.DeviceAction -ne 'None' })
    if ($needsConfirmation.Count -gt 0 -and -not $ConfirmDeviceActionComplete) {
        Write-Output 'Note: the live run also requires -ConfirmDeviceActionComplete for the Retire/Wipe row(s).'
    }
    exit 0
}

$needsDeviceConfirmation = @($validation.Rows | Where-Object { $_.DeviceAction -ne 'None' })
if ($needsDeviceConfirmation.Count -gt 0 -and -not $ConfirmDeviceActionComplete) {
    Write-Output 'Device action confirmation is required before reclaiming licenses or groups.'
    Write-Output 'Verify the Retire/Wipe action in Intune, then rerun with -ConfirmDeviceActionComplete.'
    Write-Output 'For example:'
    Write-Output '  .\scripts\Complete-IntuneOffboarding.ps1 -RequestPath .\requests\offboarding.csv -ConfirmDeviceActionComplete'
    exit 1
}

if (-not (Get-Command -Name Connect-MgGraph -ErrorAction SilentlyContinue)) {
    Write-Output 'Microsoft Graph PowerShell is not installed.'
    Write-Output 'Install it with: Install-Module Microsoft.Graph -Scope CurrentUser'
    exit 1
}

Write-Output 'Connecting to Microsoft Graph...'
Connect-MgGraph -Scopes (Get-IntuneToolkitGraphScope) -NoWelcome | Out-Null

if (-not $PSCmdlet.ShouldProcess("$(@($validation.Rows).Count) Offboard row(s)", 'Remove requested direct licenses and security group memberships')) {
    return
}

$results = @(Complete-IntuneOffboarding -RequestPath $RequestPath -ConfirmDeviceActionComplete:$ConfirmDeviceActionComplete -Confirm:$false)

if (-not [string]::IsNullOrWhiteSpace($ReportPath)) {
    Write-AuditReport -Results $results -Path $ReportPath
    Write-Output "Audit report: $ReportPath"
}

$results | Write-Output

$failed = @($results | Where-Object { $_.Status -eq 'Failed' })
Write-Output ("Rows: {0} | Succeeded: {1} | Failed: {2}" -f $results.Count, @($results | Where-Object { $_.Status -eq 'Succeeded' }).Count, $failed.Count)
if ($failed.Count -gt 0) { exit 1 }
exit 0
