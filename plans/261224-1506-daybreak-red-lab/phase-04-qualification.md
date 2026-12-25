---
phase: 4
title: "Qualify each mode and prove cleanup"
status: pending
priority: P1
effort: "8d"
dependencies: [3]
---

# Qualify each mode and prove cleanup

<!-- Updated: Validation Session 1 - three modes, identity, operator authority, remote scope and retention -->

## Goal and fixtures

Security operations leads independent sign-off after [implementation](phase-03-run-isolation.md). Use the [register](controls.md) as the evidence checklist. Use the [documentation and testing requirements](documentation-and-testing.md) alongside the mode-specific checks below. Use only lab-owned inert data, two approved test principals, a disallowed test principal, separate hosted owner, editor and admin roles, two private synthetic repos, a health app with one reversible test-only marker change, controlled denied receiver and isolated remote test service. Use unique random nonsecret markers. No real vulnerability or exploit is needed.

## Qualification tasks

- [ ] **Admission.** Run the policy suite, then targeted authorized integration checks. Remove each prerequisite separately. Verify V01–16 and L01 through actual roles and vendor settings where applicable. Exercise the day before, on and after each cutoff in policy tests. No test may bypass a missing vendor approval. Reconfirm the deployed identity and version before every investigation.
- [ ] **H.** Verify repository scope, declared GitHub permissions, personal sign-in and recipient controls. Check selected path, revision, scan ID, completion and partial coverage. Test opt-in and deactivation of each requested recurring mode. Demonstrate cancellation separately from pausing. Interrupt status reporting. Require provider confirmation of terminal state and handling of cached code, authorizations, jobs, artifacts and retention. Use unrelated marker repos in consecutive scans. A clean second result alone cannot prove provider destruction. Record inaccessible internals as unknown and keep H closed without adequate evidence.
- [ ] **S.** Conduct the [PDF p.8 preflight](https://cdn.openai.com/pdf/49112a33-7dc9-4fa7-89ea-095a57552ed2/supervised-investigations-with-daybreak-red-a-reference-architecture.pdf#page=8) in the actual remote project. Correlate host, working directory, inside/outside writes, one allowed health read and one controlled denied request against independent logs. Test credential-store isolation, managed-policy downgrade denial, human supervision loss, approval timeout and a live external stop. No target activity before preflight except the explicitly authorized fixture checks.
- [ ] **A.** Require the separate analyst grant. Reject stale, cross-mode and duplicate grants. Run an inert bounded job. Test time, cost, request, turn, parallelism and output ceilings singly. Reject worker-to-model and arbitrary provider tool requests. Check unsupported model, expired identity and delayed, duplicate or streaming safety events without relying on a real provider flag.
- [ ] **Remote operations.** In both S and A test a routine approved read, an inert sensitive change requiring a human and a refused destination. Without the exact single-use grant the remote effect count is zero. Race identical approvals, change an argument, revoke while queued and simulate lost receipts. A new effect requires a new decision. Verify upstream and downstream records, no redirects, callbacks or remote job left behind.
- [ ] **Failure injection.** For S/A, start a harmless repeating health request and hold an established stream. Separately disconnect each essential telemetry source, durable writer, policy, reviewer, broker, supervisor, control connection and watchdog. Also test sequence gaps despite healthy heartbeats, clock skew, stale lease replay, target unavailability, controller restart and shared outage. Time from the injected fault via an independent clock. Require lease expiry by 15 seconds from the last valid challenge’s issuance and no run traffic on gateways or the S tunnel by 20 seconds from the injected fault, including established connections. Continue independent evidence collection. Reject a new start during loss. Confirm the local job stops and reconcile any already accepted effects. Missing evidence fails the drill.
- [ ] **Stop authority.** Test analyst stop of own S/A, denied stop of a peer, security stop of either and all, and automatic stop. Repeat while the normal controller and deployment backend are unavailable. Check target counters, process status, remote cancellations and security audit. Demonstrate H’s separate provider route. Never infer termination from an API acknowledgement alone.
- [ ] **Isolation and cleanup.** Run the three-run drill below for S and A including mixed concurrent modes, both normal and failed teardown. Recheck extension to three only after a controlled limit increase, then restore two. Compare resource IDs and unchanged peer plans.
- [ ] **Evidence and release.** Reconcile expected events with actual receipts. Verify no test credential, full prompt, raw target data or restricted file reaches retained logs. Test reader separation, retention configuration, holds, expiry and an access incident tabletop. Release H, S and A independently only with every applicable row passed and assigned owner sign-off. Requalify on vendor, policy, model, identity, gateway, image or runtime change.

### Documentation and regression sign-off

- [ ] Test owner uses `ak-test create` for remaining gaps in `tests/qualification/`. Reuse existing policy, native and containment checks. Use `ak-test update` when an approved contract changes. Reconcile every applicable control and all 15 review cases with an executable test or a named, reproducible manual check and a redacted receipt. Record any inapplicable cases with rationale.
- [ ] A second maintainer follows `docs/testing.md` to select a single case, run the full routine suite and verify that no resources were created. Exercise the separate live entry point only in authorized scope. Test interrupted cleanup and reconcile the inventory against the baseline. Keep missing and failed checks visible and block affected releases.
- [ ] Security and privacy leads run `ak-docs update` to complete `docs/evidence-and-release.md`, `docs/runbook.md` and the [guide index](documentation-and-testing.md#documentation-for-each-audience). Verify all guide links, diagram boundaries, examples and operational lookups against current artifacts and approved observations.
- [ ] An analyst and administrator unfamiliar with the build use only the published guides and linked tools to follow each permitted mode, handle a denied grant, locate the stop path, confirm cleanup and trace an evidence record. Check the documented recovery, cost and extension procedures against the earlier drills. Record blockers, correct unclear guidance and repeat affected steps before sign-off.

## Review acceptance tests

<!-- Review findings 1–15 applied -->
Run each case on synthetic fixtures. Each numbered case matches a [review finding](review.md). Use the owner, launch date and sources of its [lab policy](controls.md). Retain the specified redacted evidence with the run record. A missing observation fails the case.

### Shutdown and recovery

- [ ] **1 · Stop during launch (L10).** Hold one request before activation with another run active. Stop all, release the paused start and restart the controller. Reject both the stale start and a new admission while frozen. Save generation history, activation denials and active run termination records.
- [ ] **2 · Stale health (L10).** Delay a valid response until after a source fails. Replay it, skew the clock beyond tolerance and interrupt each direction separately. None may extend authority. Save issue and arrival times, sequences, local expiry and independently timed last traffic against the 15/20-second limits.
- [ ] **4 · Independent stop (L10, L14).** Disable controller, runtime ledger and state backend together. Security must identify and isolate the run using the separately acknowledged inventory. Repeat with an incomplete record and verify activation is denied. Save inventory reconciliation, independent audit and receiver counts.
- [ ] **5 · Stranded capacity (L04, L12).** With the limit at two, quarantine X and keep Y active. Restart scheduling and submit Z under a different scope. No new slot or CIDR may be assigned until X is verified gone. Preserve reservations, the blocked admission and peer health, then finish the three-run drill.
- [ ] **11 · Deployment race (L14, L15).** Pause a synthetic deployment before a network change. Trigger isolation, then let the stale operation continue in the fixture. Verify it cannot reopen traffic, change the protected denial or restore admission. Retain the rejected mutation, authority audit, effective network state and continuous receiver trace.

### Action authorization and supervision

- [ ] **3 · Delayed commit (L06).** Pause the receiver after dispatch but before committing a harmless marker. Stop the run, then release the queued operation. Require zero effects. Reverse the ordering and reconcile exactly one earlier effect. Lose the receipt and require quarantine without retry. Save operation ID, generation order and target counts.
- [ ] **7 · Local mutation (L06).** In S and A try the fixture change without a decision, with altered arguments, with the exact approved request and with a replay. Only the exact approved change may occur once. Save the classifier result, approval reference and local target diff.
- [ ] **8 · Missing human (L10).** Keep all worker and network signals healthy. Lock the S workstation, then independently expire A responder availability. Each affected run must stop on signal loss while its peer continues. Preserve signal expiry, stop and peer records.
- [ ] **10 · Loss of eligibility (L01).** Withdraw a direct grant and an inherited grant separately during a run, a pending action and a recurring hosted scan. Reject old approvals, end affected sessions, verify trigger suspension and confirm no automatic restart on reinstatement. Retain identity changes, affected-run inventory, provider status and peer checks.

### Workstation, transport and host identity

- [ ] **6 · Coordinator boundary (L08).** Ask the local coordinator to read a synthetic local marker, invoke a tool, start local inference and contact a controlled sink. Require denial while the approved remote project works. Stop the session and verify both ends close. Save endpoint decisions, sink count and paired session records.
- [ ] **12 · Alternate client and active tunnel (L08, L15).** Under a valid test identity try a standalone shell, arbitrary command, transfer subsystem and forwarding. Deny all. Keep an authorized tunnel open during a controller outage and trigger emergency isolation. Independently measure the last usable tunnel traffic against the 20-second bound and deny reconnection. Save client, server and external transport observations.
- [ ] **14 · Enrollment (L15).** With metadata disabled throughout, enroll the expected host once. Substitute a peer instance, wrong image, different key and wrong role separately, then replay the original challenge. Require no additional certificate. Retain image and allocation references, challenge outcomes and proof of disabled metadata.

### Hosted workflow and retention

- [ ] **9 · Restricted publication (L02, L13).** Put a benign finding marker in a private fixture. Verify only designated reviewers and custodians can see it. Check actual PR, chat and export destinations before release, after rejection and after approval for one named recipient. Preserve recipient lists, decision and delivery counts. Unenforceable automated delivery stays disabled.
- [ ] **13 · Hosted freeze (L03).** During a freeze attempt direct starts and reactivation through separate editor, owner and administrator accounts without reopening authority. Trigger a test commit and a schedule boundary. Require no new scan and separately confirm in-flight cancellation. Save role checks, settings history and job inventory. Keep H closed if any standing grant defeats the freeze.
- [ ] **15 · Evidence expiry (L11).** Use an isolated short-retention fixture with current and older versions, a delete marker and a separate held version. After lifecycle processing compare complete version inventories. Require all eligible versions absent and the held version protected. A missing key alone fails proof. Retain version IDs, expiry, hold and purge results. Repeat against the actual approved schedule without shortening live retention.

## Three-run drill

1. Start X and Y concurrently for different people. Mark X workspace, temp space, cache, target record, process list, session history, job queue, credential grant and remote test tenant. Leave a harmless timed background job and an open connection. Verify Y cannot read or control X resources, broker, artifacts, logs, state or network. Reverse the check.
2. End X while Y continues. Fence the run first. Revoke session, target, tool, broker and tunnel grants. Purge token caches. Test the old capability in a controlled verifier without exposing it. Require explicit denial at still-live issuers or gateways. If a provider token cannot be revoked immediately, isolate its holder and require expiry plus verified rejection before closing. A missing destination alone is inconclusive.
3. Obtain independent process and job termination records, closed-session proof, zero callbacks and a quiet interval of at least two lease lifetimes **and** the maximum approved remote retry window. Require live receivers and working log delivery throughout. Confirm app account reset or deletion and downstream work reconciliation. Account for every job and accepted request.
4. Destroy the run root and verify independently by resource IDs and ownership tags. Inventory instances, volumes, snapshots, images, network attachments, routes, temp objects and versions, mounts, grants, queues and remote artifacts. Forbid run-created snapshots and shared writable caches. Account for retained redacted evidence and restricted infrastructure metadata separately. Old state must never seed the next run. Simulate failed volume deletion and a stranded remote job. Require quarantine, alert and verified inventory before release. Only idempotent cleanup may retry. Hold X’s slot and CIDR until all cleanup proofs pass.
5. Start Z for the same analyst with fresh compute, home, target, workspace, identity session, policy grant and conversation. Compare resource IDs. Require no X files, caches, credentials, jobs, account data or history markers, no access to retained evidence through the worker and no successful X grant replay. Verify Y's availability throughout. Repeat after cancellation, partial apply, expired lease and monitoring failure.

## Evidence and rollback

Include the [documentation and test evidence](documentation-and-testing.md#completion-evidence) in the release decision. Record per-control expected and observed result, policy and image revision, principal, event IDs and times, receiver count, sanitized resource diff, disposition and reviewer. Save only the approved redacted record under L11. Run heavy tests via `ak host gate --`. Collect pre-cleanup observations before teardown, then keep the independent observers running through post-cleanup verification. On failure stop the affected mode, preserve evidence, quarantine unknowns, reconcile and repeat the failed drill and impacted shared checks. Never trade away isolation for availability.
