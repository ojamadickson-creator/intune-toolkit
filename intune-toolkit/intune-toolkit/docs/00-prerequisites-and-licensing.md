# Phase 0: Prerequisites and Licensing

> Design guide only. This repository has no live tenant run or screenshot for this phase yet.

## Planned outcome

A test tenant with a licensed, cloud-only user, the Intune groups that will carry
policy and app assignments, and a Windows Autopilot profile that can enroll a test
device.

> This is a lab guide for a test tenant. Do not run the first live test against a
> production tenant or a real employee.

## What you need

1. A Microsoft 365 or Microsoft Entra test tenant with Microsoft Intune.
2. A licensed test user and at least one Windows test device. A Windows VM can be
   used for the device side if your lab can enroll it.
3. PowerShell 5.1 or later. PowerShell 7 is recommended for Microsoft Graph
   PowerShell.
4. The Microsoft Graph PowerShell SDK:

   ```powershell
   Install-Module Microsoft.Graph -Scope CurrentUser
   ```

5. An admin account that can perform the operations you are testing. The required
   role depends on the action; see the role table below.

**Cloud-only scope:** the toolkit is written for cloud-only users. If the user is
synchronized from on-premises Active Directory, use the on-premises source for the
account disable and identity attributes. The toolkit still handles the Intune
license, group, and device steps.

## Licensing

| Capability | License required | Source |
|---|---|---|
| A user can enroll a device in Intune | An Intune license assigned to the user or device. Microsoft 365 bundles such as Business Premium, E3, or E5 include Intune. | [Assign Intune licenses](https://learn.microsoft.com/en-us/intune/fundamentals/assign-licenses) · [Intune licensing](https://learn.microsoft.com/en-us/intune/fundamentals/licensing) |
| Windows Autopilot | A supported subscription: Microsoft 365 Business Premium, Microsoft 365 F1/F3, Microsoft 365 Academic A1/A3/A5, Microsoft 365 Enterprise E3/E5, EMS E3/E5, Intune for Education, or Microsoft Entra ID P1/P2 plus Intune. Users still need a license assigned to enroll. | [Windows Autopilot requirements](https://learn.microsoft.com/en-us/autopilot/requirements) |
| Manual Autopilot registration | Intune subscription, Windows automatic enrollment enabled, and Microsoft Entra ID P1 or P2. | [Manually register devices](https://learn.microsoft.com/en-us/autopilot/add-devices) |
| Intune Graph API | An active Intune license in the tenant. | [retire action](https://learn.microsoft.com/en-us/graph/api/intune-devices-manageddevice-retire?view=graph-rest-1.0) |
| Automatic MDM enrollment | Automatic MDM enrollment is a Microsoft Entra ID Premium feature. | [Set up automatic enrollment for Windows](https://learn.microsoft.com/en-us/intune/device-enrollment/windows/enable-automatic-mdm) |

Microsoft 365 **Business Premium** is a practical lab path because Microsoft lists
it among the Autopilot subscriptions and it includes Intune. Verify the exact
license list in your tenant before assigning a SKU.

## Admin roles

Use separate admin accounts in production. One lab account can hold the roles you
need, but the least-privileged role for each operation is:

| Operation | Least-privileged built-in role | Source |
|---|---|---|
| Create or manage users | User Administrator for non-admin users | [Add users to Intune](https://learn.microsoft.com/en-us/intune/fundamentals/tenant-administration/add-users) |
| Assign licenses in the Microsoft 365 admin center | License Administrator or User Administrator | [Assign or unassign licenses](https://learn.microsoft.com/en-us/microsoft-365/admin/manage/assign-licenses-to-users) |
| Manage security group membership | Groups Administrator; Intune Administrator is listed for security groups only | [Add members to a group](https://learn.microsoft.com/en-us/graph/api/group-post-members?view=graph-rest-1.0) |
| Block sign-in and revoke sessions | User Administrator for non-admin users; Privileged Authentication Administrator for admin accounts | [Revoke user access](https://learn.microsoft.com/en-us/entra/identity/users/users-revoke-access) |
| Retire or wipe a device | Help Desk Operator, School Administrator, or a custom role with the Remote tasks permission | [Retire action](https://learn.microsoft.com/en-us/intune/device-management/actions/retire) · [Wipe action](https://learn.microsoft.com/en-us/intune/device-management/actions/wipe) |
| Remove a role-assignable group membership | Privileged Role Administrator and the matching Graph permission | [Add members to a group](https://learn.microsoft.com/en-us/graph/api/group-post-members?view=graph-rest-1.0) |

The toolkit does not add users to role-assignable groups. Remove privileged role
group memberships manually with the appropriate role.

## Microsoft Graph scopes

The scripts connect with these delegated scopes. A delegated scope only works when
the signed-in admin has an Entra role that permits the operation.

| Scope | Used for |
|---|---|
| `User.ReadWrite.All` | Read, create, and update users; disable sign-in |
| `User.RevokeSessions.All` | Revoke refresh tokens and browser session cookies |
| `LicenseAssignment.ReadWrite.All` | Assign and remove direct licenses |
| `GroupMember.ReadWrite.All` | Add or remove direct group members |
| `Group.Read.All` | Validate that groups exist, are security-enabled, and are not dynamic |
| `Organization.Read.All` | Read subscribed SKUs with `Get-MgSubscribedSku` |
| `DeviceManagementManagedDevices.Read.All` | Find the managed device by user and serial |
| `DeviceManagementManagedDevices.PrivilegedOperations.All` | Queue Retire and Wipe actions |

The first consent is usually performed by an admin. If a call returns 403, check
both the granted scope and the signed-in admin role before changing the script.

## One-time Intune setup

Complete these steps once. They are the reason per-user onboarding can be a short
request row.

1. **Enable Windows automatic enrollment.** In the Intune admin center, go to
   **Devices > Device onboarding > Enrollment > Windows > Automatic Enrollment**
   and set the MDM user scope to the users or groups you are testing. Enrollment
   in Intune happens after the user joins or registers the device in Entra ID.
   Source:
   [automatic enrollment](https://learn.microsoft.com/en-us/intune/device-enrollment/windows/enable-automatic-mdm).

2. **Create the static security groups that carry Intune targeting.** In the
   Intune admin center, use **Groups > New group**. Select **Security**, choose
   **Assigned** membership, and add the user only through the toolkit or the
   admin center. Intune uses security groups for policies, apps, and administrative
   roles. Source:
   [groups for Intune](https://learn.microsoft.com/en-us/intune/fundamentals/tenant-administration/add-groups).

3. **Assign compliance, configuration, and app policies to those groups once.**
   The assignment is the repeatable part; do not add the same policy separately for
   every new hire. Source:
   [assign policies](https://learn.microsoft.com/en-us/intune/device-configuration/assign-device-profile).

4. **Create the Autopilot device group and deployment profile.** The group is a
   device group, not the user scope group. Use a security group with dynamic
   device membership based on Autopilot attributes, and assign a user-driven,
   Microsoft Entra joined Windows Autopilot profile to it. Source:
   [create device groups for Autopilot](https://learn.microsoft.com/en-us/autopilot/enrollment-autopilot) ·
   [configure Autopilot profiles](https://learn.microsoft.com/en-us/autopilot/profiles).

5. **Register the test device with Autopilot.** An OEM or reseller can do this, or
   use the manual hardware-hash flow from
   [manually register devices](https://learn.microsoft.com/en-us/autopilot/add-devices).
   The toolkit does not upload hardware hashes.

6. **Do not use licensing groups in the onboarding `GroupIds` column.** The
   onboarding script assigns a direct license. A license inherited from a group
   cannot be removed directly from the user. Mixing direct and group-based
   licensing makes removal harder to reason about. Keep the two license paths
   separate. Source:
   [Group-based licensing PowerShell examples](https://learn.microsoft.com/en-us/entra/identity/users/licensing-powershell-graph-examples).

## What to collect before a request

- The user's UPN and display name.
- `UsageLocation`, a two-letter country/region code.
- The license SKU part number from `Get-MgSubscribedSku -All`.
- The object ID of each static user security group.
- For offboarding: the Intune device serial and the chosen `Retire`, `Wipe`, or
  `None` action.

The [onboarding automation guide](02-onboarding-automation.md) shows the exact CSV
columns. The [validation checklist](validation-checklist.md) records what "done"
means.
