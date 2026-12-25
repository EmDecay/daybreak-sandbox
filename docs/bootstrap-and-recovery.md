# Bootstrap and recovery

**The three OpenTofu roots use local state as shipped.** The platform lead
must establish and qualify a remote backend before shared use. These are
deployment prerequisites and an acceptance drill for an adopting organization.
No AWS account, state migration, recovery or emergency path has been verified.
Hosted scans use [provider controls](hosted-scans.md) outside this deployment.

**IAM warning.** Policy was NOT validated — manual review required before attachment.
Have your IAM lead validate the rendered policies with IAM Access Analyzer
and test effective permissions in the authorized account.

## Before any deployment

1. **Confirm ownership.** Arrange a dedicated account with protected root
   access, billing and recovery contacts, time-limited bootstrap authority
   and a trusted same-account session issuer. Use your approved federation
   route. Check the caller once with
   [STS GetCallerIdentity](https://docs.aws.amazon.com/cli/latest/reference/sts/get-caller-identity.html)
   using the intended profile and explicit region. Compare the account and
   role with the authorization and the [provider guard](../infra/bootstrap/versions.tf).
   Stop on a mismatch. AWS federation grants no [Daybreak access](access-and-scope.md).
2. **Size the deployment.** Approve residency, a commercial region, two
   supported zones and non-overlapping control and run address pools. Compare
   existing usage, including default VPCs, with applied limits under
   [Service Quotas](https://docs.aws.amazon.com/servicequotas/latest/userguide/intro.html)
   for that account and region. Check VPCs, IP addresses, interfaces, endpoints,
   load balancers, compute and DNS capacity for the foundation and two
   simultaneous attempts. Include quarantined resources in usage. Verify the
   model provider’s quotas separately. A missing quota or price blocks launch.
3. **Approve costs.** Budget for NAT gateways and public addresses, private
   endpoints, load balancers, keys, monitoring and retained storage even with
   no active runs. Estimate VM and volume hours, endpoints, DNS, data transfer
   and model use per attempt. Finance must approve a ceiling and verify alert
   recipients. [AWS Budgets](https://docs.aws.amazon.com/cost-management/latest/userguide/budgets-managing-costs.html)
   can lag usage. Enforce run limits independently.

After a drill, a billing reader should filter
[Cost Explorer](https://docs.aws.amazon.com/cost-management/latest/userguide/ce-filtering.html)
to the dedicated account, region and drill dates, group by service and compare
with the idle baseline. Reconcile model charges through your API billing owner.
Escalate missing visibility, unexplained spend or continuing charges to finance
and the platform lead before another run.

## Deployment order

Use an isolated, encrypted working directory for each root and attempt. Keep
credentials out of configuration, backends and plans. Restrict access to the
working directory, saved plans, backups and state. Review the locked provider
and a fresh plan before each authorized change. Confirm a second plan shows
no unintended changes.

1. **Bootstrap once.** Review [inputs](../infra/bootstrap/variables.tf) and
   [state protections](../infra/bootstrap/storage.tf). Start locally only on
   controlled storage. Back up the resulting state before migration. Confirm
   the bucket, versioning, key and [role boundaries](../infra/bootstrap/access.tf).
2. **Migrate bootstrap state.** In the private deployment copy, declare a
   [partial S3 backend](https://opentofu.org/docs/language/settings/backends/configuration/)
   in each root’s `terraform` block. Combine the [bootstrap outputs](../infra/bootstrap/outputs.tf)
   `backend` and the matching `state_locations` entry as top-level backend
   settings in a private file. Preserve encryption, native locking, account
   restriction and the default workspace. Before migration, complete the
   [first-use check](#first-use-of-a-state-key). For bootstrap only, use
   `tofu init -migrate-state -backend-config=PATH` from the directory holding
   the local state, replacing `PATH` with that file. Confirm the exact source
   and destination before approving the copy. Verify the backup's lineage and
   resource IDs, account for any serial advance and record the new object version.
3. **Prove isolation and recovery** with the drill below. Rotate trust to the
   approved issuer, verify access again and retire the initial authority.
   Remove residual local copies and plans under your secure disposal policy
   after confirming the retained backup. Repeat the first-use check before
   initializing foundation and every new run attempt. Use their own backend
   files without migration. Never copy another root’s state.
4. **Build the [foundation](../infra/foundation/main.tf).** Review the
   [approved inputs](../infra/foundation/variables.tf), including public SAML
   metadata, group mappings, image digests, limits and evidence retention.
   The [service definitions](../infra/modules/control-services/tasks.tf)
   start at zero replicas. Verify image provenance, monitored alert delivery,
   independent isolation, host enrollment with metadata disabled and
   [management audit delivery](../infra/foundation/audit.tf) before activation.
   The operator must supply and test these integrations.
5. **Isolate each [run](../infra/run/main.tf).** Keep the
   [operator inventory](../infra/foundation/outputs.tf) restricted. Send only
   `run_contract` for external signing and verify the signature before use.
   A signer and verifier are required outside OpenTofu. Use a fresh state
   location per attempt. Never grant access to foundation state to obtain it.

## State access and deployment authority

Separate the identity that opens state from the identity that provisions
resources. The [backend trust policy](../infra/bootstrap/access.tf) checks
the issuer’s existing principal tags before granting a backend session.

| State root | Required on the trusted source principal | Requested on the backend session |
|---|---|---|
| Bootstrap | `StateRoot=bootstrap` | No session tags |
| Foundation | `StateRoot=foundation` | No session tags |
| Run | `StateRoot=run`, approved `RunId` and `AttemptId` | Only the same `RunId` and `AttemptId` in [`assume_role.tags`](https://opentofu.org/docs/language/settings/backends/s3/) |

The issuer verifies both lowercase UUIDs against the allocation. Substitute
them in the state key and workspace prefix. Do not let callers choose their
own tags. A mismatch must deny access. Never widen the trust policy to clear
a failed initialization.

The [deployment role](../infra/modules/identity/main.tf) has guardrails,
including a role-chaining denial. The adopter must separately authorize and
test provisioning permissions. Do not depend on that role assuming a backend
role. For each [run endpoint](../infra/modules/run-network/main.tf), the
[service owner](../infra/modules/control-services/endpoints.tf) must verify
the requesting deploy principal, service, endpoint and current reservation
before accepting the connection. Requests start pending. Acceptance alone
does not lift the run ACL or authorize a session.

## First use of a state key

The backend role can list only its workspace prefix. When the state object
is missing, [S3 can return 403 instead of 404](https://docs.aws.amazon.com/AmazonS3/latest/API/API_HeadObject.html)
on the subsequent `HeadObject`. OpenTofu stops on 403. A denial never proves
absence. Qualify this behavior in an authorized fixture before deployment.
For a verified new key returning 404, use normal initialization or migration.
Investigate unexpected denials with the IAM lead before proceeding.

If the scoped role needs an existing object, use this procedure only with
explicit authorization for a **new** key.

1. Freeze other writers. Have the state custodian independently verify the
   allocation, account, region, exact key, versioning and absence of any
   state or lock history, including delete markers. Stop on uncertainty or
   prior use and follow [recovery](#recover-one-isolated-test-state).
   A [conditional write](https://docs.aws.amazon.com/AmazonS3/latest/userguide/conditional-writes.html)
   checks only the current version and can succeed over a delete marker.
2. In a new encrypted directory outside the deployment, use the same OpenTofu
   version with only an empty `terraform {}` block, local state and no
   credentials. Run `tofu init`, review `tofu plan` for zero changes, then
   `tofu apply` and [`tofu state pull`](https://opentofu.org/docs/cli/commands/state/pull/).
   Verify the resulting local `terraform.tfstate` has a fresh lineage and
   no resources or outputs. Generate a separate file per key.
3. Using the matching short-lived **backend role**, have the custodian issue
   one [`PutObject`](https://docs.aws.amazon.com/cli/latest/reference/s3api/put-object.html)
   over TLS for that exact state key with the reviewed file as the body,
   `--if-none-match '*'`, `--expected-bucket-owner` set to the approved account,
   `--server-side-encryption aws:kms` and `--ssekms-key-id` set to the
   backend key ARN. Stop and reconcile any conflict (409 or 412), denial or
   unknown result.
   Never retry unconditionally or create a lock by hand.
4. Verify the returned version, encryption and exact contents by reading
   the object back under that role. Keep other writers frozen through
   [initialization or migration](#deployment-order) and verify native locking
   before handoff. Record the version and dispose of the local seed securely.

## Recover one isolated test state

This drill requires separate live authorization. Use an inert fixture with a
known state version and a distinct peer. Record the baseline version IDs and
resource inventory under restricted access. Keep retained evidence out of the
drill.

1. Hold the fixture lock with one authorized client. Confirm another client
   cannot acquire it and a sibling attempt cannot read or write this key.
   Release normally. If a lock persists, identify its owner and any pending
   writes. Stop if ownership is uncertain. Never bypass a lock for recovery.
2. Freeze fixture writers and verify they have stopped. Back up the current
   state and identify the last good version from the restricted receipt.
   Confirm the bucket, key, role, lineage, serial and resource ownership.
   The backend role has no general version inventory grant. If the version
   is unknown, escalate to the state custodian.
3. With exclusive recovery authority, use the backend role scoped to this
   fixture. The [bucket policy](../infra/bootstrap/storage.tf) denies object
   access to other principals. [Copy that version](https://docs.aws.amazon.com/AmazonS3/latest/userguide/RestoringPreviousVersions.html)
   to the same **fixture key** as a new version using the state KMS key.
   Preserve the displaced version. Recheck state, inventory and a fresh plan
   without applying. A peer reviewer must confirm that the sibling version
   and retained resources are unchanged. Record the restored version and
   lock results. Stop on drift, missing audit records or unexpected changes.

## Rollback and orphan checks

On interruption, close admission, revoke pending grants and preserve independent
isolation. Compare the run inventory with the security inventory and regional
AWS records by namespace, run and attempt, including partial creates. Check
instances, volumes, interfaces, endpoints, subnet associations, jobs and sessions.
Investigate missing tags or mismatched owners before removal. Discard stale
plans and review a fresh cleanup plan limited to the affected run.

Exclude the backend, foundation, audit keys, logs and retained evidence from
run teardown. Keep the slot and address reserved until security confirms
cleanup and checks the peer. If the ledger, backend or audit route fails,
retain quarantine and escalate to security and the platform lead. Restoring
state cannot reverse a resource change or authorize resuming an old attempt.

For [evidence retention](../infra/modules/evidence/storage.tf), privacy must
approve the interval and designate a separate hold authority. The evidence
reader compares complete before-and-after inventories by key and version ID,
including older versions and delete markers. Check each retention date and
hold against the approved schedule. Require expired versions to be absent
after lifecycle processing and held versions to remain readable. A missing
current key alone proves no purge. Report overdue or missing versions to
security and privacy without changing holds or overriding retention.
