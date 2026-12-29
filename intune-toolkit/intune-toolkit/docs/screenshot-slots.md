# Screenshot Slots

The seven SVG files in [`assets/screenshot-slots/`](assets/screenshot-slots/) are
labelled **SCREENSHOT SLOT** and **NO LIVE TENANT CAPTURE YET**. They show what the
future capture set must prove before anyone runs this design in a test tenant.

These files are design assets, not evidence. They use the `.svg` extension so they
cannot be mistaken for a redacted `.png` capture. The real evidence folder is
[`docs/evidence/`](evidence/README.md), and it currently contains no tenant
screenshots.

## Slot list

| Slot | Asset | Planned evidence file | What the capture must prove |
|---|---|---|---|
| 01 | [`slot-01-onboarding-plan.svg`](assets/screenshot-slots/slot-01-onboarding-plan.svg) | `01-onboarding-plan.png` | A valid request produces the ordered onboarding plan with `-PlanOnly` and no tenant writes. |
| 02 | [`slot-02-user-license-groups.svg`](assets/screenshot-slots/slot-02-user-license-groups.svg) | `02-user-license-groups.png` | The user is enabled, has a usage location, has the intended license, and is a direct member of the intended security groups. |
| 03 | [`slot-03-autopilot-profile-assigned.svg`](assets/screenshot-slots/slot-03-autopilot-profile-assigned.svg) | `03-autopilot-profile-assigned.png` | The device is registered in Autopilot and its profile status is **Assigned** with the expected profile. |
| 04 | [`slot-04-device-compliance.svg`](assets/screenshot-slots/slot-04-device-compliance.svg) | `04-device-compliance.png` | The device is enrolled, assigned to the test user, and shows the expected compliance and app delivery state. |
| 05 | [`slot-05-offboarding-start.svg`](assets/screenshot-slots/slot-05-offboarding-start.svg) | `05-offboarding-start.png` | The account is blocked and the Start report shows which action was queued. |
| 06 | [`slot-06-device-action.svg`](assets/screenshot-slots/slot-06-device-action.svg) | `06-device-action.png` | Intune shows the action result for the serial-matched device. A pending action must be labelled pending. |
| 07 | [`slot-07-offboarding-complete.svg`](assets/screenshot-slots/slot-07-offboarding-complete.svg) | `07-offboarding-complete.png` | The listed direct license and group membership are removed while the user object still exists. |

Do not rename a capture to make it look like a different check. If a lab needs an
extra check, add a row here and use the next free number.

## What the slots look like

Each slot states the planned filename and the check the future capture must prove.
The visible labels and the `.svg` extension are there to stop a design asset being
cited as a live result.

The top-level [README](../README.md#screenshot-slots) embeds slot 01 as an example.
Open any asset above in a browser to see the text at full size.

## Capture workflow

1. Run the check in a disposable test tenant and decide whether the result supports
   the claim. A queued action does not prove a completed action.
2. Capture the smallest area that proves the check. Keep the date, device name, and
   state visible if they matter to the claim.
3. Redact names, email addresses, tenant IDs, serials that identify a real employer,
   tokens, passwords, recovery keys, bypass codes, and full URLs that carry a tenant
   or account identifier.
4. Save the image under `docs/evidence/` with the planned filename, for example
   `docs/evidence/01-onboarding-plan.png`.
5. Add the file, the date, and one sentence about what it proves to
   [`docs/evidence/README.md`](evidence/README.md).
6. Leave the SVG slot in `docs/assets/screenshot-slots/`. Do not copy an SVG slot
   into the evidence folder.

The redaction checklist in [Phase 4](04-verification-and-evidence.md) and the
capture log in [the evidence README](evidence/README.md) are the source of truth for
what may be committed.
