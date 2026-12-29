# Sample Requests

These files are **fictional**. The users use the reserved `.example` domain, the
group IDs are not real tenant object IDs, and the serials are invented. They are
for `-PlanOnly` practice and Pester tests only.

- `onboarding.sample.csv`: two Onboard rows. One group, one license SKU.
- `offboarding.sample.csv`: one Wipe row and one Retire row. Both include a direct
  license and group to remove at the Complete stage.

Before a live run:

1. Copy a sample to a new file under `requests/`.
2. Replace the UPNs, usage locations, license SKU, group IDs, serials, and actions
   with lab values.
3. Run `-PlanOnly`.
4. Run live against the test tenant.

`requests/` is ignored by Git because live request files contain personal data.
