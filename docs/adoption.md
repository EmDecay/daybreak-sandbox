# Adapt the lab to your organization

Choose one or more modes independently. Use the [setup guide](setup.md)
to create your private profile and [adopter checklist](adopter-checklist.md).

Keep real identifiers, group memberships, signed decisions and receipts in a
restricted system outside this checkout. Opaque references let you change
identity providers or approval systems without exposing credentials in policy.

## Replace the example grants

1. Copy [organization.example.json](../policies/organization.example.json)
   to your private configuration store. Leave the public template unchanged.
   Set the organization reference to a stable identifier for your own mapping
   of corporate identity, approved workspace and API organization.
2. Follow [obtain and verify organizational access](access-and-scope.md#obtain-and-verify-organizational-access).
   Replace only the section being evaluated. Each grant points to a **separate**
   restricted record. Its owner must be a named accountable person in that
   system. Use opaque, non-secret IDs of up to 128 letters, digits, periods,
   hyphens or underscores, starting with a letter or digit. Map provider names
   containing other characters to internal IDs. Never paste a token or a URL.
3. Use the earliest applicable approval expiry or next mandatory review in
   UTC, for example `2027-01-15T18:00:00Z`. Set an explicit review deadline if
   the vendor grant has no end date. A change to the model, tenant, permitted
   use, identity or controls requires revalidation even before that date.

| Section | Values to resolve privately | Independent verification |
|---|---|---|
| H | Workspace, private repository, hosted consent and owner | Compare the personal connection, installation and selected paths. Check cancellation, restart denial, audience and retention in the [hosted drill](hosted-scans.md). |
| S | Workspace, signed-in model, effective Red grant and owner | Confirm an approved and an excluded identity with the actual managed client. Test inherited roles, device removal and independent tunnel shutdown. |
| A | Dedicated non-default project, exact model and program, project grant and owner | Verify membership, internal autonomy, standard retention, broker federation and every source IP. Review the [model table](https://developers.openai.com/api/docs/guides/daybreak) and [local allowlist](../policies/modes.json) together. An approved general model may require the Blue request value even with a Red project. |

From the repository root, check the selected section locally. This example
must exit 1 with `unverified-organization` because it contains placeholders.

```sh
uv run --no-cache --locked python -m services.control.profile A policies/organization.example.json
```

For your private copy, substitute the mode letter and the path to the approved
read-only file. The [checker](../services/control/profile.py) prints no profile
values. Exit 0 confirms the field checks alone. It never switches on a mode.
Unresolved sections can remain in the private copy.

## Connect the authority

The [scope schema](../policies/run.schema.json) describes one request. Keep
the scope authorization separate from the standing grant. An authenticated
control service must construct the [eligibility snapshot](../services/control/policy.py)
from a trusted directory and evidence store. Never deserialize that object,
the role, the release switches or the clock from an analyst request.

- Resolve one operator, approved roles and permitted modes. Compute effective
  access across direct, inherited and project assignments. Issue a fresh,
  never-reused revision on change. Deliver ordered changes to the
  [ledger](../services/control/ledger.py), including withdrawals before
  reinstatement. Deny renewal on stale or missing information.
- Validate the exact target, data classes, allowed tools, costs, exclusions,
  policy digest, image and time window with the scope owner. Bind these values
  to the digest of the complete, immutable scope. The reference uses sorted
  compact Python JSON and SHA-256. A digest detects changes only when an
  independent trusted issuer vouches for the expected value.
- Use [`required_checks`](../services/control/policy.py) to select receipts
  for the exact request. It combines the [mode policy](../policies/modes.json)
  with conditions for restricted hosted features, remote destinations and
  model-specific approvals. The API owner must verify any additional model
  grant even if the profile checker succeeds. Verify a receipt for each
  check against the scope, principal, mode and revision. Resolve its
  owner, source, issuance and expiry. Pass only the restricted reference and
  UTC expiry. Distinguish standing eligibility from checks that need a
  freshly isolated environment. Complete preflight inside an independently
  denied staging boundary before granting any operational authority.
- Supply a mode switch from an independent release authority only after
  [qualification](evidence-and-release.md). Keep the shipped defaults closed.
  An autonomous launch needs its own human decision. Every sensitive action
  needs another decision at the receiver.

[Fixtures](../tests/fixtures.py) show the data shape using invented identities.
They generate positive receipts for tests and must never be used as an issuer.
No vendor settings, cloud policy, images or credentials are installed by this
procedure. See the [integration boundaries](architecture.md#implementation-boundaries)
before connecting a provider.
