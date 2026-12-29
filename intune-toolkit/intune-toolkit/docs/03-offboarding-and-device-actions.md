# Phase 3: Offboarding and Device Actions

> Design guide only. This repository has no live tenant run or screenshot for this phase yet.

## Planned outcome

The leaver can no longer sign in, the correct Intune device action has been queued
for the correct device, and the direct license and listed security group
memberships are reclaimed only after the action is confirmed.

## The two-stage rule

Offboarding is deliberately split into two commands.

| Stage | Command | What it does | What it deliberately does not do |
|---|---|---|---|
| Start | `Start-IntuneOffboarding.ps1` | Blocks sign-in, revokes sessions, queues Retire or Wipe for the serial-matched device | Remove licenses, remove groups, delete the user, delete the device record |
| Complete | `Complete-IntuneOffboarding.ps1` | Removes the listed direct licenses and security group memberships | Delete the user, delete the device record, remove unlisted licenses or groups |

**Why keep the user object and license at the Start stage?** The Microsoft Intune
support team warns that Retire and Wipe actions are for devices associated with a
user; if the user is deleted before cleanup, Intune's ability to manage the
device can become limited. The same guidance says a blocked user with revoked
sessions can still receive a wipe or remove-company-data action. Keep the account
object and the license until the device action has completed. Source:
[Offboarding users from Microsoft Endpoint Manager — Microsoft Intune](https://techcommunity.microsoft.com/blog/intunecustomersuccess/offboarding-users-from-microsoft-endpoint-manager-%E2%80%93-microsoft-intune/3260365) ·
[Wipe devices](https://learn.microsoft.com/en-us/intune/device-management/actions/wipe).

The licensing documentation also warns that removing a user's license may affect
compliance or management of their managed devices, which is another reason not to
reclaim the license in the first pass. Source:
[Assign Intune licenses](https://learn.microsoft.com/en-us/intune/fundamentals/assign-licenses).

## Choose the right device action

The request row carries one explicit action. The script matches the device by both
the user principal name and the serial number, and warns when ownership and action
look like an unsafe pair.

| Situation | Action to use | Why |
|---|---|---|
| Personal or BYOD device | `Retire` | Removes managed app data, settings, and email profiles assigned by Intune. The user's personal data is not removed. |
| Corporate-owned device being returned or reassigned | `Wipe` | Resets the device to factory defaults. Data on the device cannot be recovered. |
| Lost or stolen corporate device | `Wipe` | Queues a factory reset. The device must be online to receive the action. |
| No Intune-managed device to clean | `None` | Blocks access without sending a device action. |

Sources:
[Retire action](https://learn.microsoft.com/en-us/intune/device-management/actions/retire) ·
[Wipe action](https://learn.microsoft.com/en-us/intune/device-management/actions/wipe).

Before you wipe or retire, copy recovery material you may need later. For a
Microsoft Entra joined Windows device, back up the BitLocker recovery key and
local administrator credentials; Microsoft notes that retiring or deleting the
Intune object can remove key protectors. For a supervised iOS/iPadOS or macOS
device, copy the Activation Lock bypass code before a wipe; resetting the device
settings removes the code from Intune. Sources:
[Delete device action](https://learn.microsoft.com/en-us/intune/device-management/actions/delete) ·
[Disable Activation Lock](https://learn.microsoft.com/en-us/intune/device-management/actions/disable-activation-lock).

Additional constraints:

- Wipe support depends on the platform and enrollment type. The current Microsoft
  Learn support list includes Android Enterprise corporate-owned dedicated, fully
  managed, and work profile devices, AOSP, ChromeOS, iOS/iPadOS, macOS, tvOS,
  visionOS, and Windows. It does not list Linux or Android Enterprise personally
  owned devices with a work profile. The toolkit warns about ownership but does not
  block on platform, so check the support list yourself. Source:
  [Wipe devices](https://learn.microsoft.com/en-us/intune/device-management/actions/wipe).
- The current pages state a tenant limit of 500 Wipe actions per day and 1,000
  Retire actions per day, cumulative across single, bulk, and Graph requests. Plan
  large device refreshes around those limits. Sources:
  [Wipe devices](https://learn.microsoft.com/en-us/intune/device-management/actions/wipe) ·
  [Retire action](https://learn.microsoft.com/en-us/intune/device-management/actions/retire).
- Retire on Windows also changes the Entra ID side. The current Retire page says an
  Entra joined device is unjoined from Entra ID, and its Entra ID device record is
  removed unless the device is registered in Autopilot. That is a side effect of
  Retire, not a delete call from this toolkit. Check it before you reuse a device.
  Source: [Retire action](https://learn.microsoft.com/en-us/intune/device-management/actions/retire).
- Wipe does **not** remove the Autopilot registration. If the device is leaving the
  organization, deregister it from Autopilot separately.
- A device that is offline stays pending until it checks in. Do not delete the
  user in the meantime.
- Wipe deletes data and cannot be undone. Use it only on a device you intend to
  erase.

## Start stage

Use the offboarding sample with fictional values to inspect the plan first:

```powershell
.\scripts\Start-IntuneOffboarding.ps1 `
  -RequestPath .\examples\offboarding.sample.csv -PlanOnly
```

Replace the sample user, serial, SKU, and group values with your lab values, then
run the live start stage:

```powershell
.\scripts\Start-IntuneOffboarding.ps1 `
  -RequestPath .\requests\offboarding.csv `
  -ReportPath .\reports\offboarding-start.csv
```

The script:

1. Resolves the user and, when an action is set, the device whose serial belongs
   to that user.
2. Blocks sign-in by setting `accountEnabled` to `false`.
3. Revokes refresh tokens and browser session cookies.
4. Queues `Retire` or `Wipe` for that device.
5. Returns without removing the license or group memberships.

If the user is already blocked, the script still queues the device action if it is
requested. If the account is synced from Active Directory, block it at the
on-premises source; the toolkit does not write to Active Directory.

Blocking sign-in and revoking sessions stops new tokens and refresh. It does not
make an access token that was already issued disappear. Microsoft notes that the
time between revocation and loss of access depends on the application, and an
access token can remain usable until it expires. Do not describe the Start stage as
instant removal of every active token. Source:
[Revoke user access](https://learn.microsoft.com/en-us/entra/identity/users/users-revoke-access).

The Wipe request uses the Graph v1.0 `wipe` action with
`keepEnrollmentData=false` and `keepUserData=false`, which maps to a full wipe.
The Retire request uses the Graph v1.0 `retire` action. Sources:
[wipe action](https://learn.microsoft.com/en-us/graph/api/intune-devices-manageddevice-wipe?view=graph-rest-1.0) ·
[retire action](https://learn.microsoft.com/en-us/graph/api/intune-devices-manageddevice-retire?view=graph-rest-1.0).

## Verify before completing

Sign in to the Intune admin center. Confirm the device and the action result for
the serial you named. Do not assume that "queued" means "completed." If the device
is offline, the action stays pending.

The [validation checklist](validation-checklist.md) has the concrete checkboxes.
A complete offboarding requires the account to be blocked and the device action to
be confirmed before you reclaim licenses or groups.

## Complete stage

Preview the completion plan:

```powershell
.\scripts\Complete-IntuneOffboarding.ps1 `
  -RequestPath .\examples\offboarding.sample.csv -PlanOnly
```

When the device action has completed, run the live completion stage with the
confirmation switch:

```powershell
.\scripts\Complete-IntuneOffboarding.ps1 `
  -RequestPath .\requests\offboarding.csv `
  -ConfirmDeviceActionComplete `
  -ReportPath .\reports\offboarding-complete.csv
```

The completion script refuses to remove anything if:

- The account is still enabled.
- A Retire or Wipe row was used without `-ConfirmDeviceActionComplete`.

It has no "delete user" or "delete device" path. It removes only:

- The direct license SKUs listed in `RemoveLicenseSkuPartNumbers`.
- The direct memberships in the static, non-role-assignable security groups listed
  in `RemoveGroupIds`.

If a listed group is missing, dynamic, or role-assignable, the script warns and
leaves that membership for manual action. This script is designed for direct
license assignments. It does not manage license groups; remove the relevant
license group through your normal group-licensing process.

## Manual cleanup after the toolkit

These items remain outside the script by design:

- Remove privileged role group memberships with a Privileged Role Administrator.
- Convert or remove the mailbox, OneDrive, and Teams data according to your
  retention policy.
- Deregister the device from Autopilot when it is leaving the organization.
- Delete the stale Intune device record only after the action has completed.
- Delete the Entra user only after all devices have been cleaned up and your
  retention policy allows it.

Deleting the user before device actions are complete can make the remote action
impossible. Deleting a device record is not a Wipe: for MDM devices, Microsoft
says deletion hides the device and initiates a Retire, and a server-side
"Completed" status does not confirm that the client finished the Retire. Use
Delete only after the action is complete. Source:
[Delete devices from Intune](https://learn.microsoft.com/en-us/intune/device-management/actions/delete) ·
[Retire action](https://learn.microsoft.com/en-us/intune/device-management/actions/retire) ·
[Wipe action](https://learn.microsoft.com/en-us/intune/device-management/actions/wipe).

## CSV columns used at offboarding

| Column | Required | Notes |
|---|---|---|
| `Action` | Yes | `Offboard` |
| `UserPrincipalName` | Yes | The leaver's UPN |
| `DeviceAction` | Yes | `None`, `Retire`, or `Wipe` |
| `DeviceSerial` | When `Retire` or `Wipe` | Required and matched against the user's managed device |
| `RemoveLicenseSkuPartNumbers` | Optional | Semicolon-separated SKU part numbers to remove |
| `RemoveGroupIds` | Optional | Semicolon-separated security group object IDs to remove |

The [offboarding sample](../examples/offboarding.sample.csv) uses two fictional
leavers: one with `Wipe` and one with `Retire`.

A user can have several Intune devices. Use one Offboard row per user and device
serial. The validation rejects two rows for the same user and serial, but accepts
different serials. Repeat the license and group columns if you need the first row
to carry the full reclaim list; later rows skip items that were already removed.
