# Evidence Captures

This folder is for **your own redacted lab evidence**. The repository does not
include tenant screenshots or live tenant output. A screenshot is evidence only if
it shows the check you claim it proves.

The labelled SVG design slots for the seven planned captures live in
[`../assets/screenshot-slots/`](../assets/screenshot-slots/) and are described in
[Screenshot slots](../screenshot-slots.md). They are not evidence and must not be
listed here as a completed check.

## Suggested capture set

| File | What it should prove |
|---|---|
| `01-onboarding-plan.png` | A valid onboarding request produced the expected plan |
| `02-user-license-groups.png` | The user has the intended license and group memberships |
| `03-autopilot-profile-assigned.png` | The device is registered and the expected profile is assigned |
| `04-device-compliance.png` | The enrolled device reports the expected compliance state |
| `05-offboarding-start.png` | Start blocked the account and queued the intended device action |
| `06-device-action.png` | The device action completed for the matched serial |
| `07-offboarding-complete.png` | The listed license and group memberships were removed |

Do not rename a file to make it look like a different check. If you capture an
extra step, add it to the table.

## Redaction checklist

Before you commit:

- Remove access tokens, session cookies, passwords, recovery keys, and Activation
  Lock bypass codes.
- Remove real tenant IDs, employee names, personal email addresses, phone numbers,
  and device serials that identify a real employer.
- Avoid screenshots of full URLs that contain a signed-in account or tenant ID.
- Blur or crop anything outside the check you are proving.
- Do not commit request CSVs or audit CSV reports that contain real users.

## What not to claim

- A queued device action is not a completed action.
- A user shown as a group member is not proof that the device received the policy.
- A successful command is not proof that the user could sign in or that the
  device enrolled.
- A screenshot of the portal is not a substitute for a retained redacted audit
  report when the report is the relevant evidence.

Add your entries here after capture. The checkbox list is in
[validation-checklist.md](../validation-checklist.md).
