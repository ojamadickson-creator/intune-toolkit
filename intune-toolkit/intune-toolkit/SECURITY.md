# Security Policy

## What this toolkit can do

The live scripts can:

- create or update Microsoft Entra users;
- assign and remove direct licenses;
- block sign-in and revoke sessions;
- add or remove security group memberships;
- queue Intune Retire and Wipe actions.

Wipe erases device data and cannot be undone. Retire removes company data from a
device. Treat every live run as a privileged administrative action.

## Use it safely

- Run the first test against a disposable lab tenant with test users and a test
  device.
- Use `-PlanOnly` or `-WhatIf` before a live run.
- Confirm the device serial before queueing a device action.
- Do not delete the Entra user until the Intune device action is complete.
- Keep `-ConfirmDeviceActionComplete` off until you have verified the action.
- Do not put passwords, tokens, or recovery keys in the request CSV.

## Data handling

- The onboarding script generates a temporary password and prints it once. It is
  not written to the audit report.
- Audit reports contain user principal names, device serials, and action results.
  Treat them as personal data. The repository ignores `reports/` and `requests/`
  to reduce accidental commits, but the ignore list is not a substitute for care.
- Sample files use the reserved `contoso.example` domain and fictional serials.
- No credentials, Graph auth cache, or live tenant data should be committed.

## Reporting a problem

Open a private security advisory on the GitHub repository, or contact the
maintainer through the repository profile. Include:

- the affected script or function;
- reproduction steps or a minimal request row;
- the expected and actual behavior;
- any safety impact, especially if a device action could hit the wrong device.

Do not include access tokens, real tenant identifiers, user passwords, or
unredacted employee data. Do not open a public issue for a suspected
vulnerability.

## Scope of this policy

This is a lab toolkit, not a managed service. It has not been operated against a
production tenant by the maintainers. The scripts' safety controls reduce obvious
mistakes; they do not replace change control, least-privilege roles, or a tested
backup and recovery process.
