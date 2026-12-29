# MD-102 Study Map

I use this repository as a study aid for **Exam MD-102: Managing and Securing
Microsoft 365 Endpoints by using Intune**. The mapping uses the
[study guide](https://learn.microsoft.com/en-us/credentials/certifications/resources/study-guides/md-102)
as of 27 October 2026 and the
[MD-102T00-A course](https://learn.microsoft.com/en-us/training/courses/md-102t00)
for context. I checked both pages on 20 December 2026.

This repository covers part of each domain. It does not cover every exam skill, and
no live tenant run has been recorded yet. Treat the tables below as a study index,
not as a claim of exam readiness.

## Domain map

| MD-102 domain | What this design covers | Repository location | Current state |
|---|---|---|---|
| Prepare infrastructure for devices (20–25%) | Entra join, automatic Windows enrollment, static security groups for user targeting, dynamic device groups for Autopilot, user-driven Autopilot profiles | [Phase 0](00-prerequisites-and-licensing.md), [Phase 1](01-admin-center-onboarding.md) | Designed and documented. Not built or checked in a live tenant. |
| Manage and maintain devices (25–30%) | User-driven Autopilot flow, Enrollment Status Page, group-targeted configuration profiles, Retire and Wipe actions | [Phase 1](01-admin-center-onboarding.md), [Phase 3](03-offboarding-and-device-actions.md) | Designed. The request validator and plan order are tested offline. Device actions are mocked. |
| Protect devices (15–20%) | Compliance policy delivery through group membership, BitLocker recovery key care, Activation Lock bypass code care, and pre-wipe checks | [Phase 0](00-prerequisites-and-licensing.md), [Phase 3](03-offboarding-and-device-actions.md), [Phase 4](04-verification-and-evidence.md) | Documented. The toolkit does not create security policies or inspect encryption state. |
| Manage and secure applications (15–20%) | App delivery through security group membership | [Phase 1](01-admin-center-onboarding.md), [Phase 2](02-onboarding-automation.md) | Documented. The toolkit does not package or deploy apps. |
| Optimize endpoint operations (10–15%) | PowerShell and Microsoft Graph, CSV validation, plan and apply modes, audit CSV output, redaction rules, and mocked tests | [Phase 2](02-onboarding-automation.md), [Phase 4](04-verification-and-evidence.md), [tests](../tests/IntuneToolkit.Tests.ps1) | Offline and mocked checks pass. The live Graph write path is not tenant-tested. |

The study guide uses the following weights: prepare infrastructure for devices
(20–25%), manage and maintain devices (25–30%), protect devices (15–20%), manage and
secure applications (15–20%), and optimize endpoint operations by using automation,
monitoring, and reporting (10–15%). Those weights and the objectives can change, so
check the study guide before you book the exam.

## What this repository does not build

The design leaves these MD-102 topics to separate labs or production processes:

- Conditional Access policies that require a compliant device
- Windows Hello for Business, Windows LAPS, and local group management
- Endpoint Privilege Management, Microsoft Tunnel, and Microsoft Cloud PKI
- Windows 365 and Azure Virtual Desktop
- App packaging, app protection policies, and app configuration policies
- update rings, feature updates, and Autopatch
- attack surface reduction, firewall, antivirus, and security baselines
- reporting workbooks, Endpoint Analytics, and remediation scripts
- mailbox, OneDrive, and Teams lifecycle work

The toolkit also does not delete users, delete device records, remove privileged
role group membership, deregister a device from Autopilot, or clean up an Exchange
mailbox. Those actions stay with the admin role and retention process that owns them.

## How I study with it

1. Read [Phase 0](00-prerequisites-and-licensing.md) and explain the boundary in my
   own words: which actions belong to Entra ID, which belong to Intune, and what the
   group membership handoff does.
2. Run the three `-PlanOnly` commands from the [README](../README.md#quick-start)
   and correct a copy of the sample CSV until validation is clear.
3. In a disposable test tenant, complete the one-time setup and the onboarding
   checks in [Phase 4](04-verification-and-evidence.md).
4. Run the offboarding Start, confirm the device action in Intune, then run Complete.
   Record why the license and groups wait for that confirmation.
5. Add only redacted captures to [docs/evidence](evidence/README.md), and update the
   status in the README when the checks are complete.

## Official study resources

- [MD-102T00-A course](https://learn.microsoft.com/en-us/training/courses/md-102t00)
- [MD-102 study guide](https://learn.microsoft.com/en-us/credentials/certifications/resources/study-guides/md-102)
- [Microsoft Intune documentation](https://learn.microsoft.com/en-us/mem/intune/)
- [Microsoft Graph PowerShell documentation](https://learn.microsoft.com/en-us/powershell/microsoftgraph/)
- [Windows Autopilot documentation](https://learn.microsoft.com/en-us/autopilot/)
