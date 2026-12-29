# Intune Toolkit

[![Platform - Microsoft Intune](https://img.shields.io/badge/Platform-Microsoft_Intune-0078D4?style=flat&logo=microsoft&logoColor=white)](https://learn.microsoft.com/en-us/mem/intune/)
[![Identity - Microsoft Entra ID](https://img.shields.io/badge/Identity-Microsoft_Entra_ID-0078D4?style=flat&logo=microsoftazure&logoColor=white)](https://learn.microsoft.com/en-us/entra/identity/)
[![Automation - Microsoft Graph PowerShell](https://img.shields.io/badge/Automation-Microsoft_Graph_PowerShell-5391FE?style=flat&logo=powershell&logoColor=white)](https://learn.microsoft.com/en-us/powershell/microsoftgraph/)
[![Focus - MD-102 study](https://img.shields.io/badge/Focus-MD--102_study-2EA44F?style=flat&logo=shield&logoColor=white)](https://learn.microsoft.com/en-us/training/courses/md-102t00)
[![Status - Design only](https://img.shields.io/badge/Status-Design_only-6B7280?style=flat)](docs/04-verification-and-evidence.md)

> **Design and documentation package, with no live tenant evidence yet.**
> I designed this repository to make user onboarding and offboarding easier for an
> IT administrator, while keeping Microsoft Entra ID user actions separate from
> Microsoft Intune device delivery. I validated the offline planning and mocked
> Graph tests. I have not run the tenant steps against a live tenant.

**The short version**

- **Entra ID owns the user.** Create or update the account, assign the direct
  license, manage group membership, block sign-in, and revoke sessions.
- **Intune owns device delivery.** Enrollment, Autopilot, configuration, compliance,
  apps, and remote actions such as Retire or Wipe.
- **The handoff is small.** Group membership carries the Intune assignments, and a
  device serial identifies the one device that may receive a remote action.

## What I Built

I built a CSV request design for the two lifecycle actions that an IT admin repeats
most: onboarding a user and offboarding a user. One row describes one action.

For **onboarding**, the toolkit validates the request, creates or updates the Entra
user, assigns a direct Intune license, and adds the user to the static security
groups that already target Intune apps, configuration profiles, and compliance
policies. Intune then delivers the assignments the next time the user signs in on
a prepared device.

For **offboarding**, the toolkit is split into two stages. **Start** blocks sign-in,
revokes sessions, and queues a Retire or Wipe for the serial-matched device.
**Complete** removes the listed direct licenses and security group memberships only
after the device action is confirmed. The toolkit never deletes the Entra user or
the Intune device record.

The design is deliberately conservative. The CSVs use the reserved
`contoso.example` domain, the examples use fake device serials, and the scripts
print a generated temporary password once instead of storing it in a report.

## System Boundary

I keep the two systems separate because they do different jobs. Intune does not
create or disable user accounts, and Entra ID does not deliver device policies.

| System | Actions in this design | Main tools | Left outside this toolkit |
|---|---|---|---|
| Microsoft Entra ID | Create or update users, assign direct licenses, add or remove group membership, block sign-in, revoke sessions | Microsoft Graph PowerShell, Entra and Microsoft 365 admin centers | Device enrollment, app delivery, device wipe or retire |
| Microsoft Intune | Enroll devices, assign Autopilot profiles, deliver apps and policies, evaluate compliance, queue Retire or Wipe | Intune admin center, Microsoft Graph | User creation, account disable, sign-in blocking |
| Handoff | Licensing allows enrollment; group membership starts policy and app delivery; device serial selects the remote action target | Request CSV and the phase guides | Automatic user deletion or device deletion |

The onboarding script resolves the license and groups in Entra ID before it writes.
The offboarding Start script uses Entra ID for containment and then calls Intune for
one device action. The Complete script goes back to Entra ID for license and group
reclamation. Those calls share a request row, but the ownership stays clear.

## Request Flow

![Intune Toolkit request flow](docs/assets/request-flow.png)

*One CSV request feeds an onboarding lane and a two-stage offboarding lane. The
diagram is a design asset, and it now states that no live tenant evidence exists
yet. The detailed steps are in the phase guides.*

The one-time setup is also split by system. In Entra ID and Intune, I create the
static security groups for user targeting and the dynamic device group for Autopilot.
I assign apps, compliance policies, configuration profiles, and the Autopilot
profile once. After that, onboarding only maintains the user record and membership.

## The Fastest Admin Path

**For one user, use the admin center.** The [Phase 1 guide](docs/01-admin-center-onboarding.md)
starts with the Intune admin center, where you can create the Entra user and attach
up to 20 groups during creation. You then assign the license in the Microsoft 365
admin center and prepare the Autopilot device. This path needs no PowerShell.

**For a wave of users, use one request file.** The [Phase 2 guide](docs/02-onboarding-automation.md)
covers the CSV schema, the offline plan, and the live run. Starting with `-PlanOnly`
shows the order of operations and catches bad fields before the script connects to
a tenant.

**For offboarding, use both stages.** [Phase 3](docs/03-offboarding-and-device-actions.md)
explains why a license and group removal waits until the Intune action is confirmed.
This is slower on purpose. Deleting a user or reclaiming a license too early can make
a device harder to manage.

## Licensing Prerequisites

| Capability | License or subscription | Source |
|---|---|---|
| A user can enroll a device in Intune | An Intune license assigned to the user or device. Microsoft 365 bundles such as Business Premium, E3, and E5 include Intune. | [Assign Intune licenses](https://learn.microsoft.com/en-us/intune/fundamentals/assign-licenses) · [Intune licensing](https://learn.microsoft.com/en-us/intune/fundamentals/licensing) |
| Windows Autopilot | Microsoft 365 Business Premium, Microsoft 365 F1 or F3, Microsoft 365 Academic A1, A3, or A5, Microsoft 365 Enterprise E3 or E5, EMS E3 or E5, Intune for Education, or Entra ID P1 or P2 plus Intune. Users still need a license assigned to enroll. | [Autopilot requirements](https://learn.microsoft.com/en-us/autopilot/requirements) |
| Manual Autopilot registration | Intune subscription, Windows automatic enrollment enabled, and Entra ID P1 or P2. | [Manually register devices](https://learn.microsoft.com/en-us/autopilot/add-devices) |
| Automatic Windows MDM enrollment | Automatic MDM enrollment is an Entra ID Premium feature. | [Set up automatic enrollment](https://learn.microsoft.com/en-us/intune/device-enrollment/windows/enable-automatic-mdm) |
| Intune Graph API | An active Intune license in the tenant. | [wipe action](https://learn.microsoft.com/en-us/graph/api/intune-devices-manageddevice-wipe?view=graph-rest-1.0) |

Use a test tenant and a test user. The detailed role and delegated scope tables are
in [Phase 0](docs/00-prerequisites-and-licensing.md).

## Repository Structure

```text
intune-toolkit/
├── README.md
├── CHANGELOG.md
├── CONTRIBUTING.md
├── LICENSE
├── SECURITY.md
├── .gitignore
├── .github/
│   ├── ISSUE_TEMPLATE/
│   │   ├── bug_report.md
│   │   └── feature_request.md
│   └── workflows/
│       └── ci.yml
├── docs/
│   ├── 00-prerequisites-and-licensing.md
│   ├── 01-admin-center-onboarding.md
│   ├── 02-onboarding-automation.md
│   ├── 03-offboarding-and-device-actions.md
│   ├── 04-verification-and-evidence.md
│   ├── md-102-study-map.md
│   ├── screenshot-slots.md
│   ├── troubleshooting.md
│   ├── validation-checklist.md
│   ├── references.md
│   ├── assets/
│   │   ├── request-flow.svg
│   │   ├── request-flow.png
│   │   └── screenshot-slots/
│   │       ├── slot-01-onboarding-plan.svg
│   │       ├── slot-02-user-license-groups.svg
│   │       ├── slot-03-autopilot-profile-assigned.svg
│   │       ├── slot-04-device-compliance.svg
│   │       ├── slot-05-offboarding-start.svg
│   │       ├── slot-06-device-action.svg
│   │       └── slot-07-offboarding-complete.svg
│   └── evidence/
│       └── README.md
├── examples/
│   ├── README.md
│   ├── offboarding.sample.csv
│   └── onboarding.sample.csv
├── scripts/
│   ├── Complete-IntuneOffboarding.ps1
│   ├── Invoke-IntuneOnboarding.ps1
│   └── Start-IntuneOffboarding.ps1
├── src/
│   ├── IntuneToolkit.psd1
│   └── IntuneToolkit.psm1
└── tests/
    └── IntuneToolkit.Tests.ps1
```

## Phase Guide

| Phase | Document | Focus |
|---|---|---|
| 0 | [Prerequisites and licensing](docs/00-prerequisites-and-licensing.md) | Test tenant, licenses, roles, Graph scopes, one-time Intune setup |
| 1 | [Admin center onboarding](docs/01-admin-center-onboarding.md) | No-code path for one user: create the user, license it, add groups, prepare Autopilot, verify |
| 2 | [CSV onboarding automation](docs/02-onboarding-automation.md) | Request schema, plan first, live run, generated password, audit report |
| 3 | [Offboarding and device actions](docs/03-offboarding-and-device-actions.md) | Start and Complete, Retire compared with Wipe, ownership, timing, manual cleanup |
| 4 | [Verification and evidence](docs/04-verification-and-evidence.md) | End to end checks, what to capture, and redaction rules |

Supporting documents: [MD-102 study map](docs/md-102-study-map.md) ·
[Screenshot slots](docs/screenshot-slots.md) ·
[Troubleshooting](docs/troubleshooting.md) ·
[Validation checklist](docs/validation-checklist.md) ·
[References](docs/references.md)

## Screenshot Slots

The seven files in `docs/assets/screenshot-slots/` are labelled **SCREENSHOT SLOT**
and **NO LIVE TENANT CAPTURE YET**. They are design assets, not evidence. I made
them so the future capture set is visible in the repository before a test tenant is
available.

![Screenshot slot 01: onboarding plan output, with no live tenant capture yet](docs/assets/screenshot-slots/slot-01-onboarding-plan.svg)

The full list, with the planned evidence filename and the check each image must
prove, is in [Screenshot slots](docs/screenshot-slots.md). The real capture folder
is [docs/evidence/](docs/evidence/). It currently contains no tenant screenshots.

## Quick Start

Validate the samples without a tenant or a Microsoft Graph connection:

```powershell
Import-Module .\src\IntuneToolkit.psd1

.\scripts\Invoke-IntuneOnboarding.ps1 `
  -RequestPath .\examples\onboarding.sample.csv -PlanOnly

.\scripts\Start-IntuneOffboarding.ps1 `
  -RequestPath .\examples\offboarding.sample.csv -PlanOnly

.\scripts\Complete-IntuneOffboarding.ps1 `
  -RequestPath .\examples\offboarding.sample.csv -PlanOnly
```

Run the offline test suite:

```powershell
Import-Module Pester
Invoke-Pester -Path .\tests
```

After the test tenant checks pass, replace the sample UPNs, SKU, and group IDs and
follow [Phase 2](docs/02-onboarding-automation.md) and [Phase 3](docs/03-offboarding-and-device-actions.md).
Remove the sample values before a live run. Never point the sample files at a real
tenant.

## Status and Validation

- **Design and documentation:** written. The package includes the request schema,
  system boundary, five phase guides, a study map, and seven labelled screenshot
  slots.
- **Microsoft Learn sources:** checked on 19 and 20 December 2026, with the MD-102
  course, study guide, licensing, group, and device action pages rechecked on
  20 December. The source list and claim ledger are in
  [docs/references.md](docs/references.md).
- **Offline and mocked tests:** 30 Pester tests pass locally with Pester 6.3.0 on
  PowerShell 7.6.11. The three `-PlanOnly` script paths also ran in Windows
  PowerShell 5.1.26100.10248.
- **Graph command check:** the cmdlet and parameter names used by the live path
  exist in the installed Microsoft Graph PowerShell 2.41.2. That is a metadata
  check, not a live call, and it does not prove the tenant will accept the request.
- **Live tenant:** no live Intune tenant, test user, or test device was available
  while I prepared this repository. The tenant screens may still use different labels
  or navigation. The live Graph write path, enrollment, device actions, screenshots,
  and license reclamation are not verified end to end. Treat the tenant steps as a
  lab plan to run and record, not as a result.

## Safety and Honest Limits

- **Plan first.** Every script supports `-PlanOnly`. The live module functions
  support `-WhatIf`.
- **No password in the CSV.** For a new user, the onboarding script generates a
  temporary password, prints it once, and forces a password change at the next
  sign-in. The report does not store the password.
- **Direct, static group membership only.** The onboarding script rejects dynamic
  groups, role-assignable groups, and groups that are not security enabled. Keep
  license-granting groups out of the request.
- **No silent deletion.** The toolkit never deletes an Entra user or an Intune
  device record. It also does not remove privileged role groups, convert mailboxes,
  clean OneDrive or Teams, deregister Autopilot, or delete stale records.
- **Device target is narrow.** A Retire or Wipe request must match both the user
  principal name and the serial number. The script warns when the device ownership
  and the action look like an unsafe pair.
- **Account block is not instant revocation.** Blocking sign-in and revoking sessions
  stops new tokens and refresh. An access token that was already issued can remain
  valid until it expires. Source: [Revoke user access](https://learn.microsoft.com/en-us/entra/identity/users/users-revoke-access).
- **Cloud accounts only.** The scripts do not write to on premises Active Directory.
  A synchronized user's identity changes belong at the on premises source.
- **No tenant policy automation.** The toolkit does not create apps, compliance
  policies, configuration profiles, or Autopilot profiles. It relies on the group
  and profile design from [Phase 0](docs/00-prerequisites-and-licensing.md).

## Contributing, Security, and License

Read [CONTRIBUTING.md](CONTRIBUTING.md) and [SECURITY.md](SECURITY.md). Do not commit
tokens, tenant IDs that identify a real employer, user exports, or live device lists.

The repository is licensed under the MIT License. See [LICENSE](LICENSE).

## Author

Dickson Ojama · [github.com/ojamadickson-creator](https://github.com/ojamadickson-creator)
