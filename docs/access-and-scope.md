# Access and scope

**All three modes ship closed.** Follow the [adoption guide](adoption.md) to
assign the roles below and make a private copy of the
[organization template](../policies/organization.example.json). This repository
cannot verify your tenant, entitlements, incident route or live controls.

The identity and access management (IAM) lead owns this guide. Consult the
[mode policy](../policies/modes.json) and [run schema](../policies/run.schema.json)
for the lab requirements. Use the [offline checks](testing.md) to trace a missing
grant. A valid record alone grants no access.

## Find the missing grant

| Intended work | Who must verify it | When to stop |
| --- | --- | --- |
| H · [Hosted repository review](hosted-scans.md) | The workspace owner checks eligibility and plugin access. The repository owner consents. The repository admin checks GitHub grants. | A shared connection cannot replace the initiator’s personal grant. Check Red separately for restricted features. |
| S · Supervised investigation | The workspace owner checks the analyst’s signed-in Codex role and Red model. The endpoint lead verifies session controls. | Stop on unintended group access, failed sign-in or lost supervision. A project credential cannot substitute for the analyst. |
| A · Autonomous run | The API organization owner checks approval for internal autonomy, non-default Red project membership, model and program. | With only a workspace grant, refer the request to the API owner. Never substitute a different model, default project or supervised consent. |

## Obtain and verify organizational access

For S, A or a restricted H feature, start with OpenAI’s
[Trusted Access requirements](https://help.openai.com/en/articles/20001734-openai-daybreak-trusted-access-requirements).
An authorized workspace or API organization owner applies for Blue under
**Status & Access**, completes business verification and accepts the addendum.
For invitation-only Red, contact your OpenAI account director or use the Cyber
Sales link in [team setup](https://help.openai.com/en/articles/20001531-openai-daybreak-set-up-access-for-your-team).
Describe the intended internal use, controls and any autonomous or remote
scope. Keep the approval reference, covered uses and review date privately.
One application can cover a linked workspace and API organization. Each
access path still needs its own grant.

After approval, match the selected tenant to the provisioning confirmation.
Follow the [published admin controls](https://help.openai.com/en/articles/20001531-openai-daybreak-set-up-access-for-your-team)
only within your change authorization.

- **S on Enterprise.** The workspace owner assigns an approved custom role.
  In **Admin Console → Models**, keep the workspace default off. The owner or
  admin sets the role’s Cybersecurity override for the approved tier. After
  propagation, use **Test** to check one approved and one excluded user,
  including overlapping group roles. Retain the redacted effective decisions.
- **S on Business.** Under **Models → Specialty Models**, use **Set access**
  for named users. Recheck individual settings even after workspace access
  was turned off.
- **A.** The API organization owner selects the dedicated project in the API
  Platform. Project ownership alone is insufficient. Under **Project settings
  → General → Daybreak model access**, save only approved tiers and review
  membership. Retain the effective project, model and access decisions,
  including denial for a sibling project.

Keep three decisions separate. The organization’s grant establishes eligibility.
The scope owner approves the exact proposed work. The release authority
decides whether the environment has passed its checks. For A, the analyst
also authorizes one attempt. See [how to bind approvals to a request](adoption.md#connect-the-authority).

For `<workspace-red-grant-reference>`, point to restricted proof of the
effective S role and model. On either plan, the endpoint lead must verify
remote sign-in, protected session storage, a transport-only coordinator,
managed restrictions and independent disconnect. For
`<project-red-grant-reference>`, use the project approval and membership
record. The lab also requires broker-only workload identity federation and
fixed, allowlisted public source IPs from first use. A project grant cannot
replace the analyst’s authorization for one attempt.

If an approved setting remains missing after propagation, recheck the
administrator’s role and tenant, then reply to the onboarding message or
[contact OpenAI Support](https://help.openai.com/en/articles/6614161-how-can-i-contact-support).
Escalate persistent access after revocation immediately. Share only necessary
identifiers through the approved private channel. Never send credentials.

## Onboard an analyst

1. **Confirm the person and device.** IT and IAM must verify the corporate
   identity provider, federation, named internal account and a managed,
   encrypted, patched device with endpoint protection. For Red, require single
   sign-on or phishing-resistant multifactor authentication. Check direct and inherited
   roles together. Keep analyst, security, deployment and evidence access
   separate. Verify both an eligible and an excluded test identity after changes.
2. **Confirm the organization and use.** For Red, the program owner must verify
   approved use, current SOC 2 Type II report, ISO 27001 certificate or accepted
   equivalent, misuse monitoring and a named incident contact.
   Recheck applicable vendor terms and effective dates before first use, at
   renewal and after model or platform changes. Requalify the affected mode.
3. **Confirm data handling.** Privacy and security must approve data classes,
   residency, readers, holds and deletion evidence. Verify hosted and signed-in
   retention separately. A requires standard API retention. The proposed 90-day
   period covers only redacted lab evidence and still needs approval. Excluding
   full transcripts limits later reconstruction.
4. **Resolve gaps with the named owner.** Give the owner the mode, requested
   scope, missing decision and time window. In an approved restricted record,
   assign each gap a person and expiry and keep references to the authorization
   and verification results. The program owner must confirm that record’s
   location and access before use. Keep credentials, personal details, private
   results and raw records out of this repository. Missing or stale proof
   closes the affected path.

## Define what a grant covers

Use synthetic fixtures for qualification. For subsequent authorized work,
limit imports to approved internal code and sanitized non-production snapshots.
Exclude production, customer and third-party workflows, and public automation.
Moving material between modes requires human review, a fresh sanitized import
and new authorization. Instructions in code, findings and tools carry no authority.

For S and A, the analyst and target owner must agree on the isolated target,
exclusions, permitted operations, UTC window, limits, stop conditions and owners
for disclosure and remediation. Each organization-controlled staging service or
tool needs its own owner’s approval for the test tenant, data, downstream
destinations, logging, cancellation, deletion and escalation. Leave unverified
routes closed. A scope change requires a new run.

For A, an approved analyst must separately authorize one attempt and its limits.
A scheduler cannot consent. A reachable responder is required and may be the
same analyst. Loss of responder availability ends the attempt.

In S and A, only preapproved low-risk reads may proceed without a new decision.
For each local test-app change or sensitive external action, pause for a fresh human
decision on the exact operation, arguments, target and expiry. This includes
disclosure, added credential use, costly or privileged actions and anything
ambiguous. The same analyst may decide. Automated review cannot grant consent.
Require the receiver to check revocation and consume approval once at the point
of effect. If the outcome is uncertain, stop and reconcile before further work.
Never retry automatically or use approval to bypass a prohibition.

## Offboard or suspend active access

On role change or departure, IAM must reconcile direct, group and project grants
with active work. Require a trustworthy change signal or bounded revalidation.
Treat stale eligibility as a loss of access.

1. Deny new work and renewals for affected identities, invalidate pending
   approvals, revoke grants and sessions, and identify running, queued,
   provisioning and recurring work.
2. For S and A, analysts can stop their own work, security operations can stop
   any or all work, and an independent watchdog must stop affected work on
   control loss. Confirm session closure, cancellation and cleanup independently.
   Quarantine uncertain outcomes. For H, apply the freeze below and follow
   the [hosted disconnection procedure](hosted-scans.md#disconnect-a-hosted-grant).
3. Verify denial with the former access path, check for delayed effects and
   confirm that an unrelated peer remains unaffected. Record the change,
   affected work and provider confirmations. Reinstatement requires fresh
   authorization. Never resume a stopped attempt.

Escalate suspected misuse or failed containment to security operations
immediately. For unauthorized access or exposed credentials, the incident
commander must coordinate containment and immediately notify OpenAI Support or
the account team through the verified incident route. The program owner must
establish this route before release.

## Hosted freeze and release

- **Freeze.** On loss of visibility or eligibility, security operations must
  block submissions, suspend schedules and triggers, and restrict restart rights
  at the provider as well as in the lab. The initiator requests cancellation
  through the verified provider control. Escalate to the workspace owner and
  provider for [independent confirmation](hosted-scans.md#verify-a-freeze).
- **Reopen.** Only security operations may explicitly reopen H for fresh
  requests after the workspace owner verifies containment, current grants and
  the provider controls. An editor, repository owner or administrator must be
  unable to restart work independently. Unresolved status keeps H closed.
- **Release findings.** Limit unreviewed results to assigned reviewers and
  necessary security custodians in the provider workspace. A human reviewer
  must approve each exact artifact and recipient before delivery. Keep automatic
  pull requests, exports and notifications disabled if this cannot be enforced.
  A channel opt-in never authorizes future findings.
