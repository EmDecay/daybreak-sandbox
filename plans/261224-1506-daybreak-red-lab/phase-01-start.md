---
phase: 1
title: "Confirm access and define the three release gates"
status: pending
priority: P1
effort: "5d"
dependencies: []
---

# Confirm access and define the three release gates

<!-- Updated: Validation Session 1 - three modes, identity, operator authority, remote scope and retention -->

## Goal

Separate entitlement, authorization and operational readiness before any live use. The program owner coordinates IT, workspace and API owners, privacy, security and repository owners. Start with the [control register](controls.md), [decisions](decisions.md) and [operating model](operating-model.md).

## Implementation tasks

- [ ] Program owner runs `ak-docs init` with the IAM lead. Establish `docs/README.md` as the entry point and create `docs/access-and-scope.md` for onboarding, offboarding and the three access paths. Use the [guide requirements](documentation-and-testing.md#documentation-for-each-audience). Verify V01–10 against actual business approval, legal scope, controls and incident contacts. Confirm corporate identity integration, managed devices and removal paths. Maintain references to restricted attestations outside the repository. Recheck vendor rules on build, effective dates, renewal and model change.
- [ ] Workspace owner records H plugin eligibility, personal connection, GitHub app permissions, repository consent, data flow, cloud configuration, scan types, stop authority and cleanup evidence. Separately validate S role assignment, signed-in model access, device login, enforced policies and client transport. Use effective-user tests, including unexpected group grants.
- [ ] API owner verifies A eligibility for internal autonomy, non-default project, model, explicit program, standard retention, source IPs and federation support (V09–15). Document approval evidence for any exception. No fallback to an unapproved model or project.
- [ ] Security lead creates `policies/run.schema.json` and `policies/modes.json` for H/S/A. Specify versioned inputs in the [admission sequence](operating-model.md), role permissions, mandatory evidence, expiry, eligibility and fail-closed defaults. Model A consent as a distinct action available to the approved analyst. Require fresh human action approval even after self-authorization.
- [ ] Service owners register organization-controlled remote services individually. Verify authorization, test tenant, data classes, downstream access, logging, cancellation, deletion and escalation. Reject third-party workflows. Privacy decides retention and any hold exceptions. Record the exact owner and expiry for every outstanding gate.
- [ ] Application lead uses `ak-test create` to build executable checks in `tests/policy/` with positive and negative synthetic grants, time boundaries, missing controls, access revocation, protected actions and independent mode switches. Include H-only and SA-only identities.

- [ ] Test owner establishes the [coverage map](documentation-and-testing.md#coverage-and-ownership) for the controls and review cases. Assign an owner, test layer and evidence route to each. Reassess the original effort estimate against the guide and test workload, recording assumptions and any change to phase estimates. Distinguish automated checks, authorized integration runs, manual vendor verification and remaining gaps. Map each policy test to its actual implementation.
- [ ] Program owner runs `ak-docs update` before phase close. Have a new analyst follow the index to identify the correct mode, prerequisite, scope owner and escalation route for an intentionally missing grant. Verify links and record the outcome alongside the policy suite results.

<!-- Review findings 9, 10, 13 applied -->
### Live access and hosted release

- [ ] Workspace owner defines the [hosted freeze and release procedure](operating-model.md#hosted-freeze-and-release) in `docs/access-and-scope.md`. Name the restricted audience, manual artifact and recipient approval, emergency freeze operator and explicit reopening authority. Check the provider console as well as lab controls using distinct owner, editor and administrator accounts. No automatic PR or notification may publish an unreviewed result. Keep H closed without an enforceable freeze.
- [ ] IAM lead maps direct and inherited grant changes to active runs, approvals, login sessions and hosted triggers. Require a trustworthy change signal or bounded revalidation. On removal or uncertain eligibility, revoke or suspend all affected work without interrupting unrelated users. Cover removal during a pending approval and a recurring scan in `tests/policy/`.

## Verification and rollback

Require the [phase completion evidence](documentation-and-testing.md#completion-evidence). Run the policy suite through `ak host gate --` using the selected test runner. Compare redacted decisions with V01–16, L01–03, L05–06, L11 and L13. Pass when a missing prerequisite closes only the applicable path, no app grant implies Red and no grant changes another mode. Incomplete vendor evidence permits only offline design and synthetic infrastructure work. Revoke pilot grants, disable affected paths and retain review decisions on failure. No live customer data or authorization is inferred.
