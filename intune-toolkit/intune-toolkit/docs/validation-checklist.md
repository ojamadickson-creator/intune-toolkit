# Validation Checklist

Use this checklist with a **test tenant** only. Do not tick a box until you have
verified the result. Attach redacted evidence under `docs/evidence/` and update the
top-level README's Verification Status section only when the relevant checks are
complete.

## Environment and one-time setup

- [ ] I am using a test tenant, not production.
- [ ] The test user has a Microsoft 365 or Intune license that includes Intune.
- [ ] Windows automatic Intune enrollment is enabled for the test user.
- [ ] Older test devices or users are not going to be affected.
- [ ] Static security groups exist for app, configuration, and compliance targeting.
- [ ] Policies and apps are assigned to those groups.
- [ ] The Autopilot device group and deployment profile exist.
- [ ] The test device is registered in Autopilot and shows the expected profile as
      assigned.
- [ ] I have recorded the test tenant and test user in my private lab notes, not
      in this repository.

## Plan and validation (no tenant writes)

- [ ] `.\scripts\Invoke-IntuneOnboarding.ps1 -RequestPath ... -PlanOnly` returns
      exit code 0 for a valid request.
- [ ] `.\scripts\Start-IntuneOffboarding.ps1 -RequestPath ... -PlanOnly` returns
      exit code 0 for a valid request.
- [ ] `.\scripts\Complete-IntuneOffboarding.ps1 -RequestPath ... -PlanOnly`
      returns exit code 0 for a valid request.
- [ ] A deliberately invalid row (bad UPN, missing license, missing group, bad
      action) causes validation to fail before any Graph call.
- [ ] The Pester suite passes with `Invoke-Pester -Path .\tests`.

## Onboarding

- [ ] The live run reports `Succeeded` for the new user.
- [ ] The user exists in Microsoft Entra ID and is enabled.
- [ ] The user has the requested license directly assigned.
- [ ] The user has the requested group memberships.
- [ ] Re-running the same onboarding request reports no duplicate membership and
      no duplicate license assignment.
- [ ] The user is blocked from sign-in only if that is the intended test state.
- [ ] The Autopilot device completes OOBE with the new UPN.
- [ ] The device is enrolled in Intune.
- [ ] The device receives the assigned compliance and configuration policies.
- [ ] The required apps install, or show the expected pending state.
- [ ] The user is forced to change the temporary password at first sign-in.

## Offboarding

### Start

- [ ] The user is blocked in Microsoft Entra ID.
- [ ] `Revoke-MgUserSignInSession` has completed.
- [ ] The correct device matched by UPN and serial.
- [ ] The requested `Retire` or `Wipe` action is queued.
- [ ] The user object still exists.
- [ ] The license and group memberships still exist at this stage.
- [ ] The audit report shows `Succeeded` or a clearly understood failure.

### Device action

- [ ] The device came online and received the action.
- [ ] Intune shows the action as completed for the intended serial.
- [ ] I recorded BitLocker recovery keys and local administrator credentials I
      may need.
- [ ] I recorded the Activation Lock bypass code before a wipe, if applicable.
- [ ] I did not delete the user before this point.
- [ ] I did not delete the Intune device record before this point.

### Complete

- [ ] I ran `Complete-IntuneOffboarding.ps1` with
      `-ConfirmDeviceActionComplete` when a device action was used.
- [ ] The listed direct licenses were removed.
- [ ] The listed security group memberships were removed.
- [ ] Any dynamic, missing, role-assignable, or license-group-related item was
      handled manually and noted.
- [ ] The account remains blocked.
- [ ] I have a current list of the remaining manual cleanup items: privileged
      role groups, mailbox/OneDrive/Teams, Autopilot deregistration, stale device
      record, and user deletion under retention policy.

## Repository evidence and hygiene

- [ ] Screenshots are redacted: no passwords, tokens, real tenant IDs, real
      employee names, or identifying device serials.
- [ ] The SVG screenshot slots in `docs/assets/screenshot-slots/` are not listed as
      evidence or as a completed check.
- [ ] The evidence README lists every file and what it proves.
- [ ] No CSV request with live user data is stored in the repository.
- [ ] No Graph auth cache or token is stored in the repository.
- [ ] `git status` shows only intended changes.
- [ ] The README Verification Status section is accurate.
