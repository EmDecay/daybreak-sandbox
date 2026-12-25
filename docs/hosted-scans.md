# Hosted repository scans

**H ships closed.** Your workspace owner must verify provider eligibility,
the cancellation route, audience restrictions, freeze enforcement and cleanup.
These are lab acceptance checks for repository teams. The provider controls
the job, so an AWS stop cannot establish its outcome.

Start with [organization setup](adoption.md) and
[access and scope](access-and-scope.md#find-the-missing-grant).
Use the [mode policy](../policies/modes.json) and [run schema](../policies/run.schema.json)
to identify the applicable gate and approved scope. The following checks
require separate authorization for synthetic private repositories. For an
offline check, use the [testing guide](testing.md).

## Check consent and choose coverage

1. The repository owner must consent to cloud processing of the specific
   private repository, revision, paths and intended audience. The workspace
   owner checks **Plugins** in the approved workspace for Daybreak Defense
   Factory (Preview). Follow [OpenAI’s setup guide](https://learn.chatgpt.com/docs/security/setup)
   for the initiator’s personal **Connect GitHub** grant. A shared workspace
   connection cannot be used.
2. An authorized GitHub organization owner reviews the [app installation](https://docs.github.com/en/apps/using-github-apps/reviewing-and-modifying-installed-github-apps)
   under organization **Settings → GitHub Apps → Configure**. Compare the
   requested read and write permissions with consent and restrict repository
   access to the approved selection. Check other users of an existing
   installation before changing it. A path filter cannot narrow app rights.
   If the repository is missing, ask the repository admin to check the app
   grant and personal account. Verify a sibling fixture stays inaccessible
   and a user without a personal grant cannot select the approved fixture.
3. In Daybreak, verify the selected **Cloud** environment against the consent.
   A local checkout has a different data path. The workspace owner and
   privacy lead must trace code from GitHub through cloud setup, runtime
   and stored results. Review setup downloads separately
   from runtime network access, including destinations, data residency,
   retention, cached copies and deletion. Keep unverified options disabled.
4. Choose a one-time review of the approved paths or, with explicit consent,
   the entire default branch. Obtain separate, expiring grants for each
   historical lookback, new-commit monitor, schedule and pull request review.
   Check opt-in and deactivation independently. Authorize each notification
   route separately and apply [human review](access-and-scope.md#hosted-freeze-and-release)
   to each delivery.

In your private organization file, replace `<hosted-grant-reference>` with
a reference to the restricted consent, app permissions and personal grant
record. Retain the approved repository, initiator, audience and expiry there.

For one authorized scan and its UTC window, have the workspace owner compare
the record under **Scans** with the approved repository, revision, selected paths,
trigger and actual coverage. Record the scan reference, status and any skipped
or partial coverage in approved restricted evidence. Do not infer full coverage
from a completion label. Escalate discrepancies to the repository owner.

## Verify a freeze

Follow the [emergency procedure](access-and-scope.md#hosted-freeze-and-release).
The workspace owner must establish a provider support route and confirm the
minimum cancellation and status permissions before H can open. For an affected
scan, scope provider review to its workspace, repository, scan reference and
incident window. Under **Repositories**, select the repository and review
**Continuous scanning settings**. [OpenAI documents](https://learn.chatgpt.com/docs/security/setup)
who can pause monitoring. Verify cancellation of a running job separately.

- **Can another job start?** Check settings history and job inventory. Under
  an authorized drill, test direct starts and trigger reactivation in the
  provider console and lab with distinct owner, editor and administrator
  accounts. A fixture commit and a schedule boundary must produce no new job.
- **What happened to the current job?** Obtain independent provider evidence
  of cancellation or other terminal status, isolated execution and handling
  of authorizations, outstanding jobs, caches, artifacts and retained versions.
  Pausing future work or seeing a clean second scan cannot prove deletion.

Record gaps as unknown. Escalate missing confirmations to security operations
and the provider through the workspace owner. Keep H closed until explicit
reopening. The supervised and autonomous shutdown deadlines do not apply here.

## Verify delivery

With a benign marker, check the effective audience in the workspace and at
the actual pull request, chat and export destinations. Expect no delivery
before review or after rejection. After manual approval, verify delivery only
to the named recipient for that artifact. Retain the redacted decision,
artifact digest, approved audience and delivery counts. Unexpected visibility
requires a freeze and incident review.

## Disconnect a hosted grant

1. Identify the departing user, affected repositories and any shared
   installation. Follow the [freeze procedure](#verify-a-freeze), suspend
   recurring work and verify the outcome of every in-flight scan. During
   an incident, coordinate immediate access withdrawal with security.
2. For a personal GitHub App grant, the **user** opens GitHub **Settings →
   Applications → Authorized GitHub Apps** and [revokes the relevant app](https://docs.github.com/en/apps/using-github-apps/reviewing-and-revoking-authorization-of-github-apps).
   If the user is unavailable or the connection type differs, escalate to
   the workspace and GitHub owners. Do not assume personal revocation succeeded.
3. The **organization owner** reviews [installation access](https://docs.github.com/en/apps/using-github-apps/reviewing-and-modifying-installed-github-apps)
   separately. Limit any authorized change to the affected repositories.
   Removing a shared installation could disrupt unrelated users.
4. IAM verifies that the former identity cannot start another scan and that
   unrelated approved access still works. Record the denial, trigger status,
   provider cleanup and retention evidence. Escalate any missing confirmation
   and keep the affected scope frozen.
