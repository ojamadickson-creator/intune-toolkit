# Phase 4: Verification and Evidence

> Design guide only. This repository has no live tenant run or screenshot for this phase yet.

## Planned outcome

The request has an auditable result, the user and device are in the expected state,
and any screenshots placed in the repository are redacted and clearly labeled.

**Evidence is not included in this repository yet.** The lab checklist is here; add
your own captures under [`docs/evidence/`](evidence/) after you run it in a test
tenant. Do not create fake "known good" screenshots.

## Onboarding checks

Verify all of these before closing an onboarding request.

- [ ] The CSV row passed `-PlanOnly` without errors.
- [ ] The live report shows `Status = Succeeded` for the user.
- [ ] In **Users > All users**, the user is enabled and has a usage location.
- [ ] The user has a license that includes Intune.
- [ ] The user is a direct member of each intended security group.
- [ ] The group is security-enabled and its membership type is assigned.
- [ ] On the Autopilot device, the expected deployment profile is assigned.
- [ ] The device appears in Intune, is enrolled, and is assigned to the user.
- [ ] Compliance reflects the policy you designed for the lab.
- [ ] Required apps show installed or pending installation.
- [ ] The user signs in with the temporary password and is forced to change it.

## Offboarding checks

Verify all of these before closing an offboarding request.

### After Start

- [ ] The live report shows `Status = Succeeded` for the user.
- [ ] The user's account is blocked.
- [ ] Sign-in sessions were revoked.
- [ ] The correct device is selected by both user and serial.
- [ ] The Intune Retire or Wipe action is queued or completed for that serial.
- [ ] The user object still exists.
- [ ] The license and group memberships are still present for now.

### After Complete

- [ ] You confirmed the device action in Intune.
- [ ] The completion run used `-ConfirmDeviceActionComplete` when required.
- [ ] The listed direct licenses were removed.
- [ ] The listed group memberships were removed.
- [ ] Any missing, dynamic, role-assignable, or group-based license group was
      handled manually and recorded.
- [ ] The user object is still present, or deletion was performed separately under
      your retention policy.
- [ ] Device record and Autopilot registration cleanup were handled separately.

## Useful read-only checks

These commands require Microsoft Graph PowerShell and the listed scopes. They are
diagnostic reads, not the main toolkit. Run them only against your lab tenant.

```powershell
Connect-MgGraph -Scopes @(
  'User.Read.All'
  'GroupMember.Read.All'
  'DeviceManagementManagedDevices.Read.All'
)

$upn = 'ana.torres@contoso.example'
$user = Get-MgUser -UserId $upn -Property Id, DisplayName, AccountEnabled,
  UsageLocation, AssignedLicenses

$user |
  Select-Object DisplayName, AccountEnabled, UsageLocation, AssignedLicenses

Get-MgUserMemberOf -UserId $user.Id -All |
  Select-Object Id, DisplayName, '@odata.type'

Get-MgDeviceManagementManagedDevice -All |
  Where-Object { $_.userPrincipalName -eq $upn } |
  Select-Object deviceName, serialNumber, managedDeviceOwnerType,
    complianceState, lastSyncDateTime, managementState
```

The device lookup in the toolkit uses the documented
`userPrincipalName eq '...'` filter. The example above pulls all managed devices
and filters locally so it works even if you are still diagnosing a filter issue.
Microsoft's sample also shows the server-side filter form. Source:
[managedDevices list](https://learn.microsoft.com/en-us/graph/api/intune-devices-manageddevice-list?view=graph-rest-1.0) ·
[managedDevices get](https://learn.microsoft.com/en-us/graph/api/intune-devices-manageddevice-get?view=graph-rest-1.0).

For a device action, Intune's device action report/status is the source of truth.
A queued action is not a completed action. If the device is offline, it remains
pending until it connects.

## What to capture for the portfolio

The seven planned captures have labelled SVG design slots in
[`assets/screenshot-slots/`](assets/screenshot-slots/). Read
[Screenshot slots](screenshot-slots.md) for what each image must prove. Those SVGs
are not evidence; capture a real redacted image in a test tenant and save it under
`docs/evidence/`.

Use these exact names, or keep a mapping in the evidence README:

| File | What it should show |
|---|---|
| `01-onboarding-plan.png` | Redacted `-PlanOnly` output for a sample request |
| `02-user-license-groups.png` | The user's license and group membership in Intune/Entra |
| `03-autopilot-profile-assigned.png` | The Autopilot device with the expected profile status |
| `04-device-compliance.png` | The enrolled device and its compliance state |
| `05-offboarding-start.png` | The Start report and the blocked account state |
| `06-device-action.png` | The Intune device action result for the matched serial |
| `07-offboarding-complete.png` | The Complete report and the reclaimed license/group state |

Redact before committing:

- Access tokens, session cookies, and any password.
- Real tenant IDs, employee names, email addresses, phone numbers, and device
  serials that identify a real employer.
- Any URL containing a tenant ID or a signed-in account.
- Any real business data in app names, policies, or device lists.

If a screenshot cannot be safely redacted, do not commit it. Describe the check in
the [validation checklist](validation-checklist.md) instead.

## Final sanity check

1. Run the Pester suite again after any script or request-format change.
2. Confirm the redacted evidence filenames are referenced from
   [`docs/evidence/README.md`](evidence/README.md).
3. Update the "Verification Status" section of the top-level README only after the
   relevant tenant checks are done.
