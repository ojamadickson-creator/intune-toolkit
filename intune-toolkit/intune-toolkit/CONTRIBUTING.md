# Contributing

## Rules

1. **Plan-only stays offline.** `-PlanOnly` and the module's validation/planning
   functions must work without Microsoft Graph or a tenant connection.
2. **No new delete paths without an explicit design decision.** This toolkit
   blocks access, queues device actions, and reclaims the listed licenses and
   groups. User deletion and device-record deletion remain manual.
3. **Do not add destructive defaults.** Wipe, Retire, license removal, and group
   removal must stay explicit in the request and behind the existing confirmation
   stages.
4. **Every change needs a Pester test.** Add tests for validation, plan order, or
   mocked Graph behavior. Do not mock away the behavior you claim to test.
5. **Do not commit secrets or live data.** No tokens, tenant IDs, passwords,
   request CSVs with real users, audit reports from a live tenant, or unredacted
   screenshots.
6. **Verify claims against Microsoft documentation.** Link the source in the
   relevant guide or the [verification ledger](docs/references.md). If a claim is
   not verified, label it as an assumption or leave it out.

## Local checks

The Pester suite mocks Microsoft Graph PowerShell cmdlets, so the Graph modules
must be installed even though the tests make no tenant calls.

```powershell
Install-Module Microsoft.Graph -Scope CurrentUser
Import-Module Pester -Force
Invoke-Pester -Path .\tests -PassThru -Output Detailed
```

The scripts target PowerShell 5.1 syntax. Use PowerShell 7 for the best Microsoft
Graph PowerShell experience. The CI workflow runs on `windows-latest`.

Manual checks that do not require a tenant:

```powershell
.\scripts\Invoke-IntuneOnboarding.ps1 -RequestPath .\examples\onboarding.sample.csv -PlanOnly
.\scripts\Start-IntuneOffboarding.ps1 -RequestPath .\examples\offboarding.sample.csv -PlanOnly
.\scripts\Complete-IntuneOffboarding.ps1 -RequestPath .\examples\offboarding.sample.csv -PlanOnly
```

If you change the CSV schema, update:

- `examples/*.sample.csv`
- the schema tables in the phase guides
- `Test-IntuneLifecycleRequest`
- the Pester tests

## Graph changes

Microsoft Graph PowerShell cmdlet names and Graph v1.0 action shapes can change.
Before altering a live call:

1. Check the current Microsoft Learn page for the endpoint or cmdlet.
2. Update the source in `docs/references.md` if the behavior changed.
3. Run the mocked tests and add one for the new call shape.
4. Say in the pull request that you did not run a live tenant test, if that is
   the case.

## Pull requests

Describe the problem, the change, and what you ran. State plainly if you could not
test against a live tenant. Keep unrelated formatting changes out of the same pull
request.
