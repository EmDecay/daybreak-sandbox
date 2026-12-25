---
phase: 2
title: "Model the foundation and independent controls"
status: completed
priority: P1
effort: ""
dependencies: [1]
---

# Model the foundation and independent controls

<!-- Updated: Validation Session 2 - separate repository evidence from adopter verification -->

Platform and security maintainers model the persistent services and test
their local contracts against the [scope policy](phase-01-start.md).

## Repository acceptance

- [x] Provide [bootstrap](../../infra/bootstrap/) and [foundation](../../infra/foundation/) roots with locked providers, account guards and separate state and evidence designs.
- [x] Compose [identity, control networking, evidence and control services](../../infra/foundation/main.tf). Expose the minimal [run contract](../../infra/foundation/outputs.tf) separately from operator inventory. Leave external routes and service activation closed.
- [x] Test allowed and rejected synthetic inputs in [bootstrap plans](../../infra/bootstrap/tests/) and [foundation and module plans](../../infra/foundation/tests/). Cover role separation, audit, private routes, versioning, encryption, capacity and emergency authority.
- [x] Exercise local [reservations and stop generations](../../services/control/ledger.py), [freshness checks](../../services/monitor/), [enrollment binding](../../services/control/enrollment.py) and [redacted records](../../services/evidence/records.py) under synthetic faults.
- [x] Document [architecture](../../docs/architecture.md), [recovery](../../docs/bootstrap-and-recovery.md) and [testing](../../docs/testing.md). Check the [private input templates](../../docs/examples/) against all three root variable declarations. Separate the [routine runner](../../tests/routine.py) from the guarded [integration interface](../../tests/live.py).

## Foundation acceptance gates

The [platform checklist](../../docs/adopter-checklist.md#aws-foundation-for-s-and-a)
covers actual deployment, effective IAM, backup, state recovery, independent
inventory, alerts, signed publication and distributed transactions. The local
ledger exercises ordering on one host. It cannot establish distributed safety.

## Verification and rollback

Run the [routine checks](documentation-and-testing.md#execution-and-regression-rules).
Require plan-only execution, rejection of invalid suites and inputs, durable
local freeze, fail-closed expiry and retention checks. On failure withhold
the affected artifact and rerun the root and module tests. See the
[offline evidence](plan.md#validation-log).
