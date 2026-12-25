# Organization deployment and release checklist

**Initial decision for H, S and A: closed.** Copy this checklist into your
restricted system for each installation. Choose the modes you intend to use.
H is hosted scanning, S is supervised investigation and A is autonomous work.
An H-only adopter can skip the S/A infrastructure sections. S and A share
infrastructure checks but require separate release decisions.

For every applicable item record the named owner, scope, environment, revision,
expected and observed outcome, redacted evidence reference, UTC time, expiry
and reviewer. Mark an item complete only after verification. Record a reason
for each inapplicable item. An unknown or failed required result blocks the
affected mode. Leave other modes closed unless independently approved.

Keep one private entry per check and mode. For example, a hosted review
could begin with this open entry. Replace the placeholders only in your copy.

| Check and mode | Owner and scope | Revision and UTC time | Expected and observed | Evidence | Reviewer and expiry |
|---|---|---|---|---|---|
| 13 · H | Workspace owner · approved fixture | Pending | Expect no restart during freeze. Untested. | Pending | Unassigned |

Use the [coverage map](../tests/coverage.csv) for individual controls, expected
failures and required receipts. The public repository tracks the reference
design. Keep tenant configuration, attestations and completed checklists private.
This template gives no permission to deploy, scan or contact a service.

Start with the [configuration and credential guide](setup.md).

## Access and scope

- [ ] **Program and IAM owners.** Complete [organization setup](adoption.md) and [onboarding](access-and-scope.md). Verify business and legal scope, applicable Blue and Red approvals, current compliance, internal roster, federation, strong authentication, managed devices, misuse monitoring and incident contacts. Recheck vendor terms on adoption, renewal and model change.
- [ ] **IAM lead.** Test allowed and excluded users, overlapping groups, departures and role changes. Bind fresh eligibility to sessions, runs, approvals and hosted triggers. Prove immediate withdrawal or bounded revalidation, denial on stale signals, no automatic restart and unaffected peer access.
- [ ] **H · Workspace and repository owners.** Verify personal GitHub connection, plugin eligibility, repository consent, installation permissions, cloud configuration, data flow and audience. Authorize each scan type, trigger and delivery separately. Identify who cancels, freezes and reopens work.
- [ ] **S · Workspace and endpoint owners.** Verify the signed-in workspace, effective Red role, model, device login and supported managed transport. Check access after removal without falling back to an API project.
- [ ] **A · API owner.** Verify internal autonomy approval, dedicated non-default project, membership, exact model and program, [additional model approvals](adoption.md#connect-the-authority), standard retention, mapped broker identity, short lifetimes and every approved egress IP. Document exceptions privately. Prove denial for wrong projects and unapproved models.
- [ ] **Service owners.** For each requested remote route, verify organization ownership, test tenant, exact destinations, downstream effects, data, logging, limits, revocation, cancellation, retry window, deletion and escalation. Exclude third-party workflows. Leave unverified routes disabled.
- [ ] **Privacy and security.** Approve retention by data source, residency, restricted readers, holds, purge evidence and incident handling. Decide whether the proposed 90-day lab evidence period applies. Verify hosted and signed-in provider terms independently.

## AWS foundation for S and A

Follow [bootstrap and recovery](bootstrap-and-recovery.md) and the
[implementation boundaries](architecture.md#implementation-boundaries).
Obtain separate authority before making changes.

- [ ] **Platform and finance.** Confirm dedicated account, region, two supported zones, quotas, non-overlapping address pools, capacity, cost ceiling, usage limits and alert recipients. Inventory service dependencies, source IPs and exceptions.
- [ ] **State custodian.** Verify local recovery, back up before migration, configure isolated encrypted state and locks, test contention and sibling denial, then have a second administrator recover an isolated version. Retire temporary authority and local copies only after confirmation.
- [ ] **IAM lead.** Validate rendered policies with IAM Access Analyzer before attachment. Test normal and emergency roles, federation attributes, role separation, issuer tags and denial of audit tampering. Workers receive no infrastructure credentials.
- [ ] **Platform lead.** Review the plan and deployed resources, rerun the plan for drift, verify logging delivery, alarms, resolver controls, restricted endpoints, firewall and failover IPs. Sign and independently verify the minimal foundation contract. Keep operator inventory private.
- [ ] **Control and security owners.** Supply authenticated operator endpoints, shared transactional state, protected inventory acknowledgments, deployment fencing, independent emergency authority and a redacting evidence writer. Verify admission stays frozen across restart and a stale deployment cannot reopen access.
- [ ] **Monitoring owner.** Set approved clock tolerances and human signal ages. Authenticate freshness challenges, durable receipts, workstation supervision and responder presence. Verify local expiry and stop on missing signals, including asymmetric partitions.

## Runtime integrations for S and A

- [ ] **Platform lead.** Build, sign and verify worker, target, gate and control-service images. Bind fresh host keys to the allocation, image and role independently with metadata disabled. Remove enrollment access. Verify private addressing, no instance profiles, volume deletion and complete inventory including partial creates.
- [ ] **S · Endpoint lead.** Supply the transport-only coordinator and restricted session launcher. Verify non-admin execution, bubblewrap, ephemeral SSH trust, enforced profiles, proxy, narrow paths, protected parent credentials, independent telemetry and no unrelated tools. Deny local execution, forwarding and alternate sessions. Complete the [supervised preflight](runbook.md#supervised).
- [ ] **A · Application and API leads.** Supply the trusted orchestrator, broker and isolated worker channel. Verify the [autonomous procedure](runbook.md#autonomous), separate human grant, responder, typed requests, cumulative budgets, nested tool review and halt on delayed or mid-stream provider blocks without retry.
- [ ] **Application and service owners.** Verify the real gateways authenticate every origin, destination, run and process. Test a permitted health read and a denied sibling. Require a fresh human decision for each sensitive local or remote action. Serialize the effect and one-use approval with revocation at every receiver. Disable unsupported mutations.
- [ ] **Security operations.** Connect watchdogs and independent cut-off to gateways, sessions, issuers, jobs, remote cancellation and compute. Verify existing connections terminate and affected capacity stays reserved until cleanup. Reconcile uncertain effects without replay.

## Qualification drills

Use inert fixtures. For H follow the [hosted procedure](hosted-scans.md).
For S and A use a separately authorized [integration driver](testing.md#separate-integration-boundary).
Run each applicable
[mode scenario](../plans/261224-1506-daybreak-red-lab/phase-04-qualification.md#qualification-tasks).
Record independent observations for each numbered [review case](../plans/261224-1506-daybreak-red-lab/phase-04-qualification.md#review-acceptance-tests)
below. Local tests cannot supply these observations.

- [ ] **1 · S/A.** Security verifies stop-all during provisioning and rejection after restart.
- [ ] **2 · S/A.** Monitoring verifies stale signals, clock errors, partitions and the 15-second lease and 20-second traffic limits.
- [ ] **3 · S/A.** Service owners race delayed commits with revocation and reconcile lost receipts.
- [ ] **4 · S/A.** Security isolates work during simultaneous controller, ledger and backend loss.
- [ ] **5 · S/A.** Platform verifies quarantine holds capacity through restart and completes the [three-run drill](../plans/261224-1506-daybreak-red-lab/phase-04-qualification.md#three-run-drill).
- [ ] **6 · S.** Endpoint owners prove the coordinator cannot access workstation resources or call models locally.
- [ ] **7 · S/A.** Application owners verify exactly one local effect for one exact human decision.
- [ ] **8 · S/A.** Monitoring verifies stop on loss of supervision or responder availability while the peer continues.
- [ ] **9 · H.** Reviewers prove recipient isolation, rejection and individual approval before any publication.
- [ ] **10 · All selected modes.** IAM withdraws direct and inherited grants during active work, pending decisions and recurring scans as applicable.
- [ ] **11 · S/A.** Platform proves a delayed deployment cannot reverse isolation.
- [ ] **12 · S.** Endpoint owners verify alternate-client denial, established tunnel cutoff and denied reconnection.
- [ ] **13 · H.** Workspace administrators prove owner, editor and administrator freeze enforcement and independently confirm cancellation.
- [ ] **14 · S/A.** Platform proves host enrollment rejects substitution and replay.
- [ ] **15 · All selected modes.** Privacy reconciles complete version inventories, delete markers, holds and expiry against the approved schedule.

## Release decision

- [ ] **Test owner.** Verify all applicable control receipts, independent observations, interrupted cleanup, peer isolation and retained assets. Resolve failures and repeat affected drills. For S/A, compare plans and inventories before and after the authorized capacity extension and return to two slots.
- [ ] **Analyst and administrator.** Have unfamiliar operators follow the guides to identify a missing grant, stop work, trace evidence and confirm cleanup. Verify cost, recovery and extension procedures where applicable. Correct gaps and repeat.
- [ ] **Security and privacy leads.** Complete the [evidence review](evidence-and-release.md), access incident exercise and owner sign-off separately for each selected mode. On failure [stop and contain](runbook.md#stop-and-contain), quarantine unknowns and retain evidence. Requalify after material changes.

| Mode | Decision | Owner and reviewer | Evidence reference | Review deadline |
|---|---|---|---|---|
| H | Closed | Unassigned | Pending | Unset |
| S | Closed | Unassigned | Pending | Unset |
| A | Closed | Unassigned | Pending | Unset |
