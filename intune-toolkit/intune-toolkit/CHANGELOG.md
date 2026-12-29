# Changelog

## 0.3.0 — 2026-12-20

Clarified the design-only scope and the boundary between the two systems.

- Added seven labelled SVG screenshot slots and a capture guide. They are design
  assets and are not tenant evidence.
- Reframed the README around a design and documentation package with no live tenant
  evidence yet.
- Added a Microsoft Entra ID versus Microsoft Intune system boundary table.
- Added an MD-102 study map, including what this repository does not build.
- Corrected the license attribution and the Microsoft Graph action limits.
- Added a test for the disabled-user guard and checked the Wipe request body.

## 0.2.0 — 2026-12-19

Rebuilt around the Intune user lifecycle.

- Replaced the backup/audit prototype with CSV-driven onboarding and offboarding.
- Added `Invoke-IntuneOnboarding.ps1`.
- Added two-stage offboarding: `Start-IntuneOffboarding.ps1` and
  `Complete-IntuneOffboarding.ps1`.
- Added an offline validation and planning layer with `-PlanOnly` and `-WhatIf`.
- Added a request-flow diagram and phase guides.
- Added Pester tests for validation, plan order, and mocked Graph orchestration.
- Added safety controls: direct static group membership only, no user or device
  deletion, generated passwords that are not written to reports, and a guard that
  refuses reclamation while the account is still enabled.

## 0.1.0 — 2026-12-19

Initial backup/audit prototype. Superseded by the 0.2.0 lifecycle rebuild.
