# Phase 1: Admin Center Onboarding

> Design guide only. This repository has no live tenant run or screenshot for this phase yet.

## Planned outcome

One licensed user exists in Microsoft Entra ID, belongs to the Intune security
groups, and can sign in on a prepared Windows Autopilot device.

This is the fastest path for a **single user** and the path to use when you do not
want to run PowerShell. For a wave of users, use the
[CSV onboarding flow](02-onboarding-automation.md).

## Before the user arrives

Complete the one-time setup in [Phase 0](00-prerequisites-and-licensing.md):

- Automatic Intune enrollment is enabled for the test users.
- Static security groups exist for the Intune app, configuration, and compliance
  assignments.
- Policies and apps are already assigned to those groups.
- The Windows Autopilot device group and profile exist, and the test device is
  registered and showing an assigned profile.

The user scope group and the Autopilot device group are different things. The
user group controls apps and policies after sign-in. The device group controls
which Autopilot profile the device receives before sign-in.

## Recommended sequence

### 1. Create the Entra user

Sign in to the Intune admin center with an account that can manage users, such as
User Administrator.

1. Open **Users > All users**.
2. Select **New user > Create new user**.
3. On the **Basics** tab, enter the user principal name, display name, password
   choice, and account enabled state. New users created here are directed to
   change the password at first sign-in.
4. On **Properties**, enter the usage location and any job information you need.
   The usage location is required before a license can be assigned.
5. On **Assignments**, select **+ Add group** and choose up to 20 groups. This is
   the convenient part: attach the Intune scope groups while you create the user.
6. Select **Review + create**, then **Create**.

Source: [Add and manage users for Microsoft Intune](https://learn.microsoft.com/en-us/intune/fundamentals/tenant-administration/add-users).

**Already have the user?** Skip to the next step. If the account is synced from
Active Directory, create and manage the identity in the source directory; the
group assignment can still be done here.

### 2. Assign the Intune license

The current Microsoft guidance sends license assignment to the Microsoft 365
admin center.

1. Sign in to the [Microsoft 365 admin center](https://admin.microsoft.com).
2. Go to **Users > Active users** and select the user.
3. Open **Licenses and apps**.
4. Set the location if it is blank, select **Intune** or another license that
   includes Intune, and select **Save changes**.

Source: [Assign Intune licenses to users](https://learn.microsoft.com/en-us/intune/fundamentals/assign-licenses) ·
[Create a user in Intune and assign a license](https://learn.microsoft.com/en-us/intune/fundamentals/tenant-administration/quickstart-create-user).

A user must be licensed before they can enroll a device. Adding the user to an
Intune group does not replace the license.

### 3. Register the device in Autopilot

Do this once for the test device. For a manual lab device:

1. Sign in to the device.
2. Open an elevated Windows PowerShell prompt.
3. Collect the hardware hash with the Microsoft `Get-WindowsAutopilotInfo` script.
   Microsoft documents two modes:
   - Save `AutopilotHWID.csv` locally, then upload it in the Intune admin center.
   - Run `Get-WindowsAutopilotInfo -Online` from the device to upload directly.
4. In the Intune admin center, confirm the device appears under
   **Devices > Windows > Enrollment > Windows Autopilot > Devices**. The device
   group's membership rule should add it.

Source: [Manually register devices with Windows Autopilot](https://learn.microsoft.com/en-us/autopilot/add-devices).

The device must have the Autopilot profile assigned before deployment. In the
Autopilot devices list, monitor the **Profile status** column for **Assigned** and
check that the expected profile name is present. Source:
[Configure Autopilot profiles](https://learn.microsoft.com/en-us/autopilot/profiles).

### 4. Let the user go through Autopilot

1. Start the device at the out-of-box experience.
2. Select the correct region and keyboard.
3. Sign in with the new user's UPN and temporary password.
4. Let the enrollment status page finish.
5. Sign in to Windows and allow the group-targeted apps and policies to apply.

The exact OOBE steps depend on the Autopilot profile settings. A user-driven
Microsoft Entra joined profile is the expected lab choice. Source:
[Configure Autopilot profiles](https://learn.microsoft.com/en-us/autopilot/profiles).

### 5. Verify before closing the request

Use the [Phase 4 verification guide](04-verification-and-evidence.md). At
minimum, confirm:

- The user is enabled, has a usage location, and has the Intune license.
- The user is a direct member of the intended security groups.
- The user's device is enrolled, appears in Intune, and receives the expected
  profile.
- Compliance shows compliant or in-grace-period as appropriate for the lab.
- The intended apps appear as installed or pending installation.

The planned screenshots for the user, Autopilot device, compliance state, and apps
are listed in [Screenshot slots](screenshot-slots.md). The SVG slots are design
assets, not evidence.

## What this path does not do

- It does not create Intune policies or apps. Those are assigned to groups once.
- It does not make the device appear in Autopilot by magic. Registration happens
  through an OEM/reseller, hardware hash, or another supported registration
  method.
- It does not replace the license. Group membership alone is not enough.
- It does not delete the user at offboarding. See
  [Phase 3](03-offboarding-and-device-actions.md).
