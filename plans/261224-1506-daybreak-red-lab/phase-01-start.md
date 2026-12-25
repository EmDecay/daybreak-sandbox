---
phase: 1
title: "Define portable grants and admission policy"
status: completed
priority: P1
effort: ""
dependencies: []
---

# Define portable grants and admission policy

<!-- Updated: Validation Session 2 - separate repository evidence from adopter verification -->

The program and IAM maintainers provide a way to evaluate each mode with
synthetic identities. No organization needs to supply a live grant.

## Repository acceptance

- [x] Publish [navigation](../../docs/README.md), [access and scope](../../docs/access-and-scope.md), [adoption instructions](../../docs/adoption.md) and the [configuration and credential guide](../../docs/setup.md) covering onboarding, removal, denied grants and escalation.
- [x] Ship an [organization template](../../policies/organization.example.json) that fails the [profile check](../../services/control/profile.py) until the selected section is resolved.
- [x] Define the [scope schema](../../policies/run.schema.json), [closed defaults and roles](../../policies/modes.json) and [admission checks](../../services/control/policy.py). Separate H, S, A, per-attempt consent and human action approval.
- [x] Exercise [synthetic admission and authority](../../tests/policy/) with mode-specific identities, time boundaries, missing evidence, inherited grant loss, recurring scans and pending decisions.
- [x] Map checks, owners, manual gaps and required receipts in the [coverage map](../../tests/coverage.csv). Preserve the installation estimate separately from repository progress.

## Live access and hosted release

The [organization checklist](../../docs/adopter-checklist.md#access-and-scope)
assigns the actual approvals, incidents, identity, retention and destination
decisions. H requires [provider freeze and individual release](../../docs/access-and-scope.md#hosted-freeze-and-release).
A working plugin alone never establishes Red eligibility.

## Verification and rollback

Follow the [missing-grant example](../../docs/testing.md#first-check) and run
the policy suite. Require denial of the affected request with other eligible
modes unchanged. Reopen this phase if a placeholder or missing receipt can
authorize work. See the [offline evidence](plan.md#validation-log).
