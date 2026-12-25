---
phase: 2
title: "Bootstrap the account and independent controls"
status: pending
priority: P1
effort: "10d"
dependencies: [1]
---

# Bootstrap the account and independent controls

<!-- Updated: Validation Session 1 - three modes, identity, operator authority, remote scope and retention -->

## Goal

Platform engineering builds the persistent roots and trusted services described in [AWS decisions](aws-opentofu.md). Depends on the scope contract, account authority, approved region and corporate IdP information from [phase 1](phase-01-start.md). H vendor configuration stays separate.

## Implementation tasks

- [ ] Create `infra/bootstrap/`, `infra/foundation/` and `infra/modules/{identity,control-network,evidence,control-services}/`. Use constrained providers, explicit account guard, typed contracts and root dependency locks. Verify local state recovery before backend migration, then test a protected backup and retire local copies.
- [ ] Create named federation roles and policy tests for analyst, approver action, security stop, evidence review, build, deployment and service roles. The approver action is available to the same eligible analyst. No shared human identity, agent infrastructure credentials or analyst privilege to disable monitoring. Verify both normal and emergency access independently.
- [ ] Create the VPC, subnets, routing, resolvers, endpoint services, fixed egress and control access from scratch. Inventory every API dependency, zone, public source IP and remote exception. Review region, capacity, data location and cost. Publish only the signed foundation outputs required by `infra/run/`.
- [ ] Build `services/control/`, `services/monitor/` and `services/evidence/`. Implement an authenticated run ledger, independent stop identities, lease expiry, append-only evidence with redaction before storage and source health checks. Provision protected compute, queues or event delivery, encryption, audit and alarms through the foundation root. Keep emergency access independent of deploy state.
- [ ] Platform lead runs `ak-docs update` to add `docs/bootstrap-and-recovery.md` and `docs/architecture.md` to the index. Cover deployment order, state recovery, troubleshooting, quotas, cost drivers and shutdown exclusions. Include a reviewed trust diagram and link module interfaces to their declarations. Verify a second administrator can identify the target account and recover isolated state using the guide.

- [ ] Platform engineering runs `ak-test create` for `infra/bootstrap/tests/` and `infra/foundation/tests/`. Implement the [native assertions](documentation-and-testing.md#opentofu-coverage) for both roots and the identity, control-network, evidence and control-services modules. Test valid configurations and rejected inputs. Independently verify locking, state recovery and effective IAM under authorized integration scope.
- [ ] Test owner implements the [routine and live test entry points](documentation-and-testing.md#execution-and-regression-rules). Prove the routine command rejects implicit or explicit apply, missing suites and empty selections. Include deterministic checks for grant expiry, admission freeze, stale health and redaction. Add `docs/testing.md` to the index and update the coverage map with the tested commands, permissions and cleanup procedure.

<!-- Review findings 1, 2, 4, 8, 11, 14, 15 applied -->
### Foundation acceptance gates

- [ ] Control service owner makes stop-all a durable admission freeze and generation change before listing runs. Reject overlapping starts, late activation, stale renewal and automatic reopening after restart. Require a fresh grant on reopening. Store each reservation through verified cleanup.
- [ ] Monitoring owner implements [source and human freshness checks](operating-model.md#lease-and-supervision-checks). Validate per-source challenges, sequence, issuance age and clock uncertainty. Use separate protected signals for S supervision and A responder availability. Require local expiry during asymmetric partitions.
- [ ] Security owner provisions the [independent inventory and isolation authority](aws-opentofu.md#emergency-isolation) outside run state. Verify the normal deploy role cannot remove active denials or reopen sessions. Require a separate security path during simultaneous controller, runtime ledger and backend loss, including while an apply is pending.
- [ ] Platform owner proves [host enrollment](aws-opentofu.md#host-enrollment) on an isolated fixture with metadata disabled before signing off on the image. Record positive binding and negative substitution and replay results. Stop image promotion if the binding cannot be established.
- [ ] Privacy owner defines per-version retention, lifecycle, hold and purge checks in `docs/bootstrap-and-recovery.md`. Capture current and older object versions, delete markers, hold state and expiry processing. Verify a separate held fixture survives the ordinary deletion window.

## Verification and rollback

Follow the [execution rules](documentation-and-testing.md#execution-and-regression-rules) and record [completion evidence](documentation-and-testing.md#completion-evidence). Require explicit `command = plan` in every routine OpenTofu test run. Check the empty-account plan against L01, L04, L10–11 and L14–15. Verify wrong-account rejection, least privilege, encrypted state recovery, secret exclusion and closed control paths. After a separately authorized integration apply require a second plan with no unintended changes and reconcile all test resources.

If quotas, identity or costs fail, deny new runs. If the backend or audit path fails, freeze changes, exercise independent stop, recover a reviewed state version and reconcile live inventory and stop generations before authorizing a fresh plan. Never replay an interrupted apply against a stopped run. Preserve keys, audit and evidence throughout. Never destroy the backend to roll back a run.
