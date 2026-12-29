# Troubleshooting

The first step is always the same: run the request with `-PlanOnly`. It catches
format problems without a tenant connection. For a tenant problem, check the
signed-in admin's role and the delegated scopes before changing the scripts.

## Connection and permission problems

| Symptom | Likely cause | What to do |
|---|---|---|
| `Connect-MgGraph` is not recognized | Microsoft Graph PowerShell is not installed for this PowerShell version | Run `Install-Module Microsoft.Graph -Scope CurrentUser` in the same PowerShell host |
| A Graph call returns 403 | The delegated scope is not consented, or the admin role cannot perform the operation | Reconnect after consent; compare the role with [Phase 0](00-prerequisites-and-licensing.md) |
| `Get-MgSubscribedSku` is denied | `Organization.Read.All` is missing | Connect with the scopes returned by `Get-IntuneToolkitGraphScope` |
| A user is created but enrollment still fails | The user has no Intune license, or enrollment is not enabled for them | Check the license in the Microsoft 365 admin center and the MDM user scope in Intune |
| The script connects to the wrong tenant | The current Graph session points at a different tenant | Disconnect with `Disconnect-MgGraph`, then reconnect to the intended test tenant |

## Request and plan problems

| Symptom | Likely cause | What to do |
|---|---|---|
| `Validation failed: ... UserPrincipalName ...` | The UPN is empty or not email-shaped | Correct the CSV row; keep the real tenant domain |
| `Validation failed: ... duplicate UserPrincipalName` | The same user appears twice for the same action | Remove the duplicate row |
| `LicenseSkuPartNumber is required` | The license cell is blank | Add the SKU part number; find it with `Get-MgSubscribedSku -All` |
| `LicenseSkuPartNumber '...' was not found` | Typo or a SKU that is not in the tenant | Use the exact `SkuPartNumber` value, not the display name |
| `LicenseSkuPartNumber ... is not enabled` | The SKU is suspended/disabled or fully unavailable | Check `CapabilityStatus` and available licenses in the tenant |
| `GroupIds must contain at least one` | The onboarding row has no group | Add at least one static security group object ID |
| `GroupIds contains a value that is not a GUID` | A display name, comma, or space was used | Use the group object ID; separate multiple IDs with semicolons |
| `Group '...' is not security-enabled` | The row points at a non-security group | Create or choose a security-enabled Microsoft Entra group |
| `Group '...' uses dynamic membership` | The script only adds direct membership | Use an assigned/static group for the onboarding scope list |
| `Group '...' is role-assignable` | The row points at a privileged role group | Do not use role-assignable groups for normal onboarding; assign privileged roles separately |
| `No Onboard rows found` | The file contains only Offboard rows, or the action is misspelled | Check the `Action` column; use `Onboard` or `Offboard` |
| `DeviceAction is required` | The Offboard row has no action | Put `None`, `Retire`, or `Wipe` in the cell |
| `DeviceSerial is required` | A Retire/Wipe row has no serial | Add the serial from the Intune device record or use `None` |

## Onboarding problems

| Symptom | Likely cause | What to do |
|---|---|---|
| `User exists but is disabled` | The account is blocked | Confirm this is a deliberate rehire, then use `-EnableExistingAccount`; otherwise fix the identity first |
| A synced user rejects updates | The on-premises directory is the source of authority | Update the identity at the on-premises source; the toolkit does not write to Active Directory |
| A new user got a temporary password but the user lost it | The password is shown once and not stored | Reset the password in the Microsoft 365/Entra admin center |
| An existing user has a license but the script assigns another | The license was assigned to a different SKU | Check `AssignedLicenses`; this toolkit only compares the requested SKU |
| A group that grants a license was included in `GroupIds` | This toolkit handles direct licenses only. A license inherited from a group cannot be removed directly from the user. | Remove the license group from `GroupIds`; manage group-based licensing separately |

## Intune device problems

| Symptom | Likely cause | What to do |
|---|---|---|
| `No Intune-managed device with serial ...` | Wrong user, wrong serial, device not enrolled, or device record already gone | Check `Devices > All devices`; confirm the device primary user and serial |
| More than one device matched | Duplicate serial or stale record | Resolve the duplicate in Intune before running the action |
| Wipe or Retire stays pending | The device is offline, asleep, or not checking in | Bring the device online; the action applies at check-in |
| Wipe is rejected on a mobile device | The platform does not support Wipe | Check the [Wipe support table](https://learn.microsoft.com/en-us/intune/device-management/actions/wipe) |
| Wipe completed but the device still appears in Autopilot | Wipe does not remove Autopilot registration | Deregister the device from Autopilot separately when it leaves the organization |
| The device still appears in Intune after Retire | Retire removes the device at check-in; it stays listed until then | Wait for check-in or use Delete only after the action is complete |
| The device action fails after the user was deleted | The official guidance warns that deleting a user before device cleanup can limit Intune's ability to manage the device | Prevent this order next time; treat recovery as a support issue, not an assumption about an automatic fix |

## Offboarding completion problems

| Symptom | Likely cause | What to do |
|---|---|---|
| `The account is still enabled` | Start was not run, or the identity was re-enabled | Run and verify Start before Complete |
| `Device action ... has not been confirmed` | The completion command is missing the confirmation switch | Verify the action in Intune, then rerun with `-ConfirmDeviceActionComplete` |
| A listed group is skipped | It is dynamic, missing, or role-assignable | Remove it manually with the appropriate admin role, or remove it from the list if it is not in scope |
| A listed license is skipped | It is not a direct assignment or the SKU is not in the tenant | Check the user's assigned licenses; use the license-group path for group-based licensing |
| The mailbox or OneDrive still exists | The toolkit intentionally does not manage those workloads | Handle them in the Microsoft 365 admin center under your retention process |

## Tests and local tooling

| Symptom | Likely cause | What to do |
|---|---|---|
| `Invoke-Pester` is not recognized | Pester is not installed | `Install-Module Pester -Scope CurrentUser -Force` |
| Tests fail after a Graph change | A mocked or live assumption changed | Re-read the test expectation and the Microsoft Graph PowerShell change; do not hide the failure |
| Plan output still shows the old row | You edited a different file or the request file is cached by the editor | Re-run against the absolute path and confirm the file timestamp |

## If you are still stuck

Open an issue with:

- The command you ran.
- The text of the error.
- The PowerShell version and Microsoft Graph PowerShell version.
- Whether you were using `-PlanOnly` or a live connection.

Remove tokens, passwords, tenant IDs, real user names, and device serials before
posting. This repository does not have access to your tenant and cannot diagnose a
tenant-side permission or device connectivity problem from a screenshot alone.
