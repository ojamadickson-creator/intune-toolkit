# Phase 2: CSV Onboarding Automation

> Design guide only. This repository has no live tenant run or screenshot for this phase yet.

## Planned outcome

A CSV row with `Action=Onboard` is validated offline, shown as a plan, and then
used to create or update the Entra user, assign a direct Intune license, and add
the requested static security groups.

## Request schema

Use one header row. Semicolons separate multiple IDs or SKU part numbers inside a
single cell. The sample files in `examples/` contain every column.

| Column | Onboard use | Notes |
|---|---|---|
| `Action` | Required | `Onboard` or `Offboard` |
| `UserPrincipalName` | Required | Email-style UPN, for example `ana.torres@contoso.example` |
| `DisplayName` | Required | Name shown in the directory |
| `GivenName` | Optional | First name |
| `Surname` | Optional | Last name |
| `MailNickname` | Optional | Defaults to the UPN prefix when creating a new user |
| `JobTitle` | Optional | Updated on an existing user when supplied |
| `Department` | Optional | Updated on an existing user when supplied |
| `OfficeLocation` | Optional | Updated on an existing user when supplied |
| `UsageLocation` | Required | Two-letter country/region code, such as `US` or `GB` |
| `LicenseSkuPartNumber` | Required | Direct license to assign, such as `SPE_E3` |
| `GroupIds` | Required | Semicolon-separated object IDs of static security groups |
| `DeviceSerial` | Not used | Offboarding field |
| `DeviceAction` | Not used | Offboarding field |
| `RemoveLicenseSkuPartNumbers` | Not used | Offboarding field |
| `RemoveGroupIds` | Not used | Offboarding field |

**Do not put passwords in this CSV.** The script generates a temporary password for
each new user, prints it once, and sets the account to force a password change at
the next sign-in. That password is not stored in the report.

**Keep license-granting groups out of `GroupIds`.** This flow assigns a direct
license. Group-based licensing should be handled through its own group design.

## Resolve the tenant values first

Connect with the scopes you need for discovery, then list the SKU part numbers:

```powershell
Connect-MgGraph -Scopes 'Organization.Read.All','Group.Read.All'

Get-MgSubscribedSku -All |
  Select-Object SkuPartNumber, SkuId, CapabilityStatus
```

Pick the license that includes Intune. Use its `SkuPartNumber` in the CSV.

Find the object ID of a static security group:

```powershell
Get-MgGroup -Filter "displayName eq 'SG-Intune-Onboarding'" |
  Select-Object Id, DisplayName, SecurityEnabled, MembershipRule, IsAssignableToRole
```

The group must be security-enabled, have no `MembershipRule` (not dynamic), and not
be role-assignable. The onboarding script re-checks this in the tenant. See
[groups for Intune](https://learn.microsoft.com/en-us/intune/fundamentals/tenant-administration/add-groups).

## Plan, then apply

### 1. Preview without a tenant connection

```powershell
.\scripts\Invoke-IntuneOnboarding.ps1 `
  -RequestPath .\examples\onboarding.sample.csv -PlanOnly
```

`-PlanOnly` validates the file and prints the ordered steps. It does not connect
to Microsoft Graph and does not prove that the SKU or group IDs exist. Use it to
catch typos, missing fields, invalid GUIDs, and bad actions before touching a
tenant.

The same thing works through the module:

```powershell
Import-Module .\src\IntuneToolkit.psd1
Get-IntuneLifecyclePlan -Action Onboard -Path .\examples\onboarding.sample.csv
```

### 2. Run against the test tenant

Replace the sample UPNs, SKU, and group IDs first. Run the live script:

```powershell
.\scripts\Invoke-IntuneOnboarding.ps1 `
  -RequestPath .\requests\onboarding.csv `
  -ReportPath .\reports\onboarding.csv
```

The script connects with the scopes in Phase 0. It asks for confirmation once for
the file. Each row is then processed in order. A failed row does not stop later
rows; the summary and exit code show whether any row failed.

### 3. Read the result

Results contain:

- `UserPrincipalName`
- `Status`: `Succeeded`, `Failed`, `WhatIf`, or `Skipped`
- `Changes`: what the script created, updated, assigned, or skipped
- `Warnings` and `Error`

Example of a successful new-user change list:

```text
Created user. Temporary password was shown once in the console and is not stored in this report.
Assigned license SPE_E3.
Added to group 'SG-Intune-Onboarding' (11111111-1111-1111-1111-111111111111).
```

Give the temporary password to the user through an approved secure channel. It is
shown once and is never written to the audit CSV.

## What the script changes

For a **new** user:

1. Resolves the license SKU.
2. Validates each group.
3. Creates the Entra user with the supplied attributes.
4. Assigns the direct license.
5. Adds direct membership to each group.

For an **existing active** user, it:

- Updates the supplied display name, given name, surname, job title, department,
  and office location only when the value differs.
- Updates the usage location if needed.
- Assigns the license only if it is missing.
- Adds only missing group memberships.

It is safe to re-run after fixing a typo; it does not create duplicate group
memberships or reassign a license that is already on the user.

An existing **disabled** user is not silently reactivated. Re-enable it
deliberately with `-EnableExistingAccount` or fix the identity in the admin center.
An existing user synced from on-premises Active Directory may reject identity
attribute updates; that is a source-of-authority constraint, not a script bug.

## What the script does not change

- It does not create or assign Intune compliance, configuration, or app policies.
  Those are assigned to the groups once.
- It does not register a device in Autopilot or upload hardware hashes.
- It does not manage group-based licensing.
- It does not delete users.
- It does not upload files or store credentials.

## Re-run safety

Every write is gated by PowerShell's confirmation mechanism. Use `-WhatIf` on the
module function or `-PlanOnly` on the script for a non-writing preview. A live run
uses the current tenant state for users and licenses; group IDs and SKU part
numbers are resolved by the tenant, so a typo is reported before any user write for
that row.

## Planned evidence

- The `-PlanOnly` output for the request file.
- The redacted audit CSV from `-ReportPath`.
- A screenshot of the user in Intune showing the license and group membership.
- The device after sign-in, showing enrollment and compliance. See
  [Phase 4](04-verification-and-evidence.md).

The labelled design slots for the user, Autopilot, compliance, and app captures are
in [Screenshot slots](screenshot-slots.md). Do not treat an SVG slot as evidence.
