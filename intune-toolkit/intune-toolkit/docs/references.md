# References and Verification Ledger

Sources were checked on **19 and 20 December 2026**. I rechecked the MD-102 course,
the study guide, licensing, group membership, and device action pages on
20 December 2026. Microsoft documentation changes; recheck a source before relying
on a procedure in a live tenant. This repository's tenant-facing procedures are
based on the sources below, but no live tenant run is claimed; see the top-level
README's Status and Validation.

## Core sources

### MD-102 course and exam materials

- [Course MD-102T00-A: Manage and secure Microsoft 365 endpoints by using Intune](https://learn.microsoft.com/en-us/training/courses/md-102t00)
- [Study guide for Exam MD-102](https://learn.microsoft.com/en-us/credentials/certifications/resources/study-guides/md-102)

### Microsoft Intune and Microsoft Entra ID

- [Add and manage users for Microsoft Intune](https://learn.microsoft.com/en-us/intune/fundamentals/tenant-administration/add-users)
- [Assign Microsoft Intune licenses](https://learn.microsoft.com/en-us/intune/fundamentals/assign-licenses)
- [Microsoft Intune licensing](https://learn.microsoft.com/en-us/intune/fundamentals/licensing)
- [Create a user in Intune and assign a license](https://learn.microsoft.com/en-us/intune/fundamentals/tenant-administration/quickstart-create-user)
- [Use groups to organize users and devices for Microsoft Intune](https://learn.microsoft.com/en-us/intune/fundamentals/tenant-administration/add-groups)
- [Assign policies in Microsoft Intune](https://learn.microsoft.com/en-us/intune/device-configuration/assign-device-profile)
- [Set up automatic enrollment for Windows devices](https://learn.microsoft.com/en-us/intune/device-enrollment/windows/enable-automatic-mdm)
- [Revoke user access in an emergency](https://learn.microsoft.com/en-us/entra/identity/users/users-revoke-access)
- [Assign or unassign licenses for users in the Microsoft 365 admin center](https://learn.microsoft.com/en-us/microsoft-365/admin/manage/assign-licenses-to-users)
- [Assign or unassign licenses to a group in the Microsoft 365 admin center](https://learn.microsoft.com/en-us/microsoft-365/admin/manage/manage-group-licenses?view=o365-worldwide)
- [Group-based licensing PowerShell examples](https://learn.microsoft.com/en-us/entra/identity/users/licensing-powershell-graph-examples)

### Windows Autopilot

- [Windows Autopilot requirements](https://learn.microsoft.com/en-us/autopilot/requirements)
- [Manually register devices with Windows Autopilot](https://learn.microsoft.com/en-us/autopilot/add-devices)
- [Create device groups for Windows Autopilot](https://learn.microsoft.com/en-us/autopilot/enrollment-autopilot)
- [Configure Windows Autopilot profiles](https://learn.microsoft.com/en-us/autopilot/profiles)
- [Windows Autopilot scenarios](https://learn.microsoft.com/en-us/autopilot/tutorial/autopilot-scenarios)

### Device offboarding

- [Wipe devices with Microsoft Intune](https://learn.microsoft.com/en-us/intune/device-management/actions/wipe)
- [Device action: retire](https://learn.microsoft.com/en-us/intune/device-management/actions/retire)
- [Delete a device with Microsoft Intune](https://learn.microsoft.com/en-us/intune/device-management/actions/delete)
- [Disable Activation Lock with Microsoft Intune](https://learn.microsoft.com/en-us/intune/device-management/actions/disable-activation-lock)
- [Offboarding users from Microsoft Endpoint Manager — Microsoft Intune](https://techcommunity.microsoft.com/blog/intunecustomersuccess/offboarding-users-from-microsoft-endpoint-manager-%E2%80%93-microsoft-intune/3260365) — Microsoft Intune Support Team blog

### Microsoft Graph

- [List managedDevices](https://learn.microsoft.com/en-us/graph/api/intune-devices-manageddevice-list?view=graph-rest-1.0)
- [Get managedDevice](https://learn.microsoft.com/en-us/graph/api/intune-devices-manageddevice-get?view=graph-rest-1.0)
- [retire action](https://learn.microsoft.com/en-us/graph/api/intune-devices-manageddevice-retire?view=graph-rest-1.0)
- [wipe action](https://learn.microsoft.com/en-us/graph/api/intune-devices-manageddevice-wipe?view=graph-rest-1.0)
- [Delete managedDevice](https://learn.microsoft.com/en-us/graph/api/intune-devices-manageddevice-delete?view=graph-rest-1.0)
- [Update user](https://learn.microsoft.com/en-us/graph/api/user-update?view=graph-rest-1.0)
- [user: revokeSignInSessions](https://learn.microsoft.com/en-us/graph/api/user-revokesigninsessions?view=graph-rest-1.0)
- [user: assignLicense](https://learn.microsoft.com/en-us/graph/api/user-assignlicense?view=graph-rest-1.0)
- [Add members to a group](https://learn.microsoft.com/en-us/graph/api/group-post-members?view=graph-rest-1.0)
- [Remove a group member](https://learn.microsoft.com/en-us/graph/api/group-delete-members?view=graph-rest-1.0)

### Microsoft Graph PowerShell

- [Install the Microsoft Graph PowerShell SDK](https://learn.microsoft.com/en-us/powershell/microsoftgraph/installation?view=graph-powershell-1.0)
- [Microsoft Graph PowerShell SDK overview](https://learn.microsoft.com/en-us/powershell/microsoftgraph/overview?view=graph-powershell-1.0)
- [New-MgUser](https://learn.microsoft.com/en-us/powershell/module/microsoft.graph.users/new-mguser?view=graph-powershell-1.0)
- [Update-MgUser](https://learn.microsoft.com/en-us/powershell/module/microsoft.graph.users/update-mguser?view=graph-powershell-1.0)
- [Set-MgUserLicense](https://learn.microsoft.com/en-us/powershell/module/microsoft.graph.users.actions/set-mguserlicense?view=graph-powershell-1.0)
- [Revoke-MgUserSignInSession](https://learn.microsoft.com/en-us/powershell/module/microsoft.graph.users.actions/revoke-mgusersigninsession?view=graph-powershell-1.0)
- [New-MgGroupMember](https://learn.microsoft.com/en-us/powershell/module/microsoft.graph.groups/new-mggroupmember?view=graph-powershell-1.0)
- [Remove-MgGroupMemberDirectoryObjectByRef](https://learn.microsoft.com/en-us/powershell/module/microsoft.graph.groups/remove-mggroupmemberdirectoryobjectbyref?view=graph-powershell-1.0)
- [Get-MgSubscribedSku](https://learn.microsoft.com/en-us/powershell/module/microsoft.graph.identity.directorymanagement/get-mgsubscribedsku?view=graph-powershell-1.0)
- [Invoke-MgRetireDeviceManagementManagedDevice](https://learn.microsoft.com/en-us/powershell/module/microsoft.graph.devicemanagement/invoke-mgretiredevicemanagementmanageddevice?view=graph-powershell-1.0)

## Verification ledger

| Claim used in this repository | Source | Check |
|---|---|---|
| Intune users are Microsoft Entra users; a user must be licensed before enrolling devices. | [Add users](https://learn.microsoft.com/en-us/intune/fundamentals/tenant-administration/add-users), [Assign licenses](https://learn.microsoft.com/en-us/intune/fundamentals/assign-licenses) | Checked 20 Dec 2026 |
| The Intune admin center can create a user and add up to 20 groups at creation; usage location is required before licensing. | [Add users](https://learn.microsoft.com/en-us/intune/fundamentals/tenant-administration/add-users), [Create user and license](https://learn.microsoft.com/en-us/intune/fundamentals/tenant-administration/quickstart-create-user), [Group license assignment](https://learn.microsoft.com/en-us/microsoft-365/admin/manage/manage-group-licenses?view=o365-worldwide) | Checked 20 Dec 2026 |
| Account license assignment is done in the Microsoft 365 admin center in current guidance. | [Assign Intune licenses](https://learn.microsoft.com/en-us/intune/fundamentals/assign-licenses) | Checked 20 Dec 2026 |
| Dynamic membership group members cannot be removed through the members API. | [Remove a group member](https://learn.microsoft.com/en-us/graph/api/group-delete-members?view=graph-rest-1.0) | Checked 20 Dec 2026 |
| Removing group membership must use `/$ref`; without it, an app with user-management permissions can delete the member object. | [Remove a group member](https://learn.microsoft.com/en-us/graph/api/group-delete-members?view=graph-rest-1.0) | Checked 20 Dec 2026 |
| Intune uses security-enabled groups and supports assigned and dynamic membership. | [Groups for Intune](https://learn.microsoft.com/en-us/intune/fundamentals/tenant-administration/add-groups) | Checked 20 Dec 2026 |
| Windows Autopilot requires a supported license, automatic enrollment, and a registered device; manual registration needs Intune, automatic enrollment, and Entra ID P1/P2. | [Autopilot requirements](https://learn.microsoft.com/en-us/autopilot/requirements), [Manual registration](https://learn.microsoft.com/en-us/autopilot/add-devices) | Checked 20 Dec 2026 |
| The Autopilot device group is separate from the user group, and a user-driven Entra join profile is assigned to a device group. | [Autopilot device groups](https://learn.microsoft.com/en-us/autopilot/enrollment-autopilot), [Autopilot profiles](https://learn.microsoft.com/en-us/autopilot/profiles) | Checked 20 Dec 2026 |
| Retire removes company data and leaves personal data; Wipe restores factory defaults. | [Retire action](https://learn.microsoft.com/en-us/intune/device-management/actions/retire), [Wipe action](https://learn.microsoft.com/en-us/intune/device-management/actions/wipe) | Checked 20 Dec 2026 |
| Wipe does not remove Autopilot registration. | [Wipe devices](https://learn.microsoft.com/en-us/intune/device-management/actions/wipe) | Checked 20 Dec 2026 |
| The Wipe platform list does not include Linux or Android Enterprise personally owned devices with a work profile. | [Wipe devices](https://learn.microsoft.com/en-us/intune/device-management/actions/wipe) | Checked 20 Dec 2026 |
| A queued wipe applies when the device is online and checks in. | [Wipe devices](https://learn.microsoft.com/en-us/intune/device-management/actions/wipe) | Checked 20 Dec 2026 |
| Intune caps Wipe at 500 actions and Retire at 1,000 actions per tenant per day. | [Wipe devices](https://learn.microsoft.com/en-us/intune/device-management/actions/wipe), [Retire action](https://learn.microsoft.com/en-us/intune/device-management/actions/retire) | Checked 20 Dec 2026 |
| On Windows, Retire can unjoin an Entra joined device and remove its Entra ID device record unless it is registered in Autopilot. | [Retire action](https://learn.microsoft.com/en-us/intune/device-management/actions/retire) | Checked 20 Dec 2026 |
| The Delete action for Windows triggers Retire; a Completed delete status means the server side finished, not that the device finished the Retire. | [Delete action](https://learn.microsoft.com/en-us/intune/device-management/actions/delete) | Checked 20 Dec 2026 |
| Recording BitLocker recovery keys and local admin credentials before retire/delete is advised for Entra joined devices. | [Delete device](https://learn.microsoft.com/en-us/intune/device-management/actions/delete), [Retire action](https://learn.microsoft.com/en-us/intune/device-management/actions/retire) | Checked 20 Dec 2026 |
| The Activation Lock bypass code should be copied before a wipe; resetting device settings removes it from Intune. | [Disable Activation Lock](https://learn.microsoft.com/en-us/intune/device-management/actions/disable-activation-lock) | Checked 20 Dec 2026 |
| The Microsoft Intune support team says to retire or wipe devices before deleting the Entra user; blocked/revoked users can still receive wipe actions. | [Intune support blog](https://techcommunity.microsoft.com/blog/intunecustomersuccess/offboarding-users-from-microsoft-endpoint-manager-%E2%80%93-microsoft-intune/3260365) | Checked 20 Dec 2026 |
| Removing a license might affect management or compliance of managed devices. | [Assign Intune licenses](https://learn.microsoft.com/en-us/intune/fundamentals/assign-licenses) | Checked 20 Dec 2026 |
| A license inherited from group membership cannot be removed directly from the user. | [Group-based licensing PowerShell examples](https://learn.microsoft.com/en-us/entra/identity/users/licensing-powershell-graph-examples) | Checked 20 Dec 2026 |
| Blocking sign-in and revoking sessions stops new tokens, but an access token can remain usable until it expires. | [Revoke user access](https://learn.microsoft.com/en-us/entra/identity/users/users-revoke-access) | Checked 20 Dec 2026 |
| `retire` and `wipe` Graph actions require `DeviceManagementManagedDevices.PrivilegedOperations.All`; device reads require `DeviceManagementManagedDevices.Read.All`. | [Graph retire](https://learn.microsoft.com/en-us/graph/api/intune-devices-manageddevice-retire?view=graph-rest-1.0), [Graph wipe](https://learn.microsoft.com/en-us/graph/api/intune-devices-manageddevice-wipe?view=graph-rest-1.0), [Graph list](https://learn.microsoft.com/en-us/graph/api/intune-devices-manageddevice-list?view=graph-rest-1.0) | Checked 19 Dec 2026 |
| `revokeSignInSessions` requires `User.RevokeSessions.All` as the least-privileged delegated permission. | [revokeSignInSessions](https://learn.microsoft.com/en-us/graph/api/user-revokesigninsessions?view=graph-rest-1.0) | Checked 20 Dec 2026 |
| `assignLicense` requires `LicenseAssignment.ReadWrite.All` as the least-privileged delegated permission. | [assignLicense](https://learn.microsoft.com/en-us/graph/api/user-assignlicense?view=graph-rest-1.0) | Checked 19 Dec 2026 |
| `Get-MgSubscribedSku` can use `Organization.Read.All`. | [Get-MgSubscribedSku](https://learn.microsoft.com/en-us/powershell/module/microsoft.graph.identity.directorymanagement/get-mgsubscribedsku?view=graph-powershell-1.0) | Checked 20 Dec 2026 |
| PowerShell 7 is recommended for Microsoft Graph PowerShell; Windows PowerShell 5.1 is supported. | [Install Graph PowerShell](https://learn.microsoft.com/en-us/powershell/microsoftgraph/installation?view=graph-powershell-1.0), [Graph PowerShell overview](https://learn.microsoft.com/en-us/powershell/microsoftgraph/overview?view=graph-powershell-1.0) | Checked 19 Dec 2026 |
| MD-102 objectives as of 27 October 2026 include preparing infrastructure, managing/maintaining devices, protecting devices, managing/securing applications, and optimizing endpoint operations with automation, monitoring, and reporting. | [MD-102 study guide](https://learn.microsoft.com/en-us/credentials/certifications/resources/study-guides/md-102) | Checked 20 Dec 2026 |

## Explicitly not verified in this repository

- No live Intune tenant, test user, or test device was used to generate the
  committed files. The scripts were validated with local Pester tests and mocked
  Graph calls. The cmdlet parameter names used by the live path exist in installed
  Microsoft Graph PowerShell 2.41.2, but no live request was sent and that check
  does not prove the API call will succeed.
- The tenant-facing click paths and Graph actions have **not** been executed
  end-to-end. Use the [validation checklist](validation-checklist.md) in a test
  tenant.
- Autopilot hardware-hash upload and Intune policy/app creation are documented
  workflows here, not toolkit automation.
- Deleting a user, deleting a device record, mailbox handling, OneDrive/Teams
  cleanup, privileged role group removal, and Autopilot deregistration remain
  manual tasks.
