---
title: "Daybreak Red containment lab"
description: "Plan three independently qualified workflows, with disposable AWS environments for two concurrent analysts."
status: pending
priority: P1
effort: "38d"
tags: [infra, auth, security]
blockedBy: []
blocks: []
created: 2026-12-24
---

# Daybreak Red containment lab

## Overview

Plan three independently qualified workflows, with disposable AWS environments for two concurrent analysts. Hosted repository scanning uses provider controls. Supervised investigations use signed-in Codex. Autonomous runs use a dedicated OpenAI API project and an explicit analyst grant. Each sensitive external action needs its own human decision.

**Status.** Planning only. No entitlement, infrastructure or operating control has been verified in a live tenant. The initial 38-day engineering estimate predates the expanded documentation and testing requirements. Reassess it during phase 1. Vendor approvals and procurement are excluded. No Git branch, existing infrastructure code, tests, project documentation or prior plan existed at intake. The [reference index](../../reference-docs/Agent-Containment-Lab-References.md) was the only project source.

## Read in order

1. [Decisions, unsupported assumptions and unresolved gates](decisions.md)
2. [Control register with sources, owners and tests](controls.md)
3. [Operating model, egress paths, stop authority and control loss](operating-model.md)
4. [AWS trade-offs, greenfield networking and OpenTofu contracts](aws-opentofu.md)
5. [Required documentation, test coverage and release evidence](documentation-and-testing.md)

## Phases

| # | Phase | Status |
|---|---|---|
| 1 | [Confirm access and define the three release gates](./phase-01-start.md) | Pending |
| 2 | [Bootstrap the account and independent controls](./phase-02-foundation.md) | Pending |
| 3 | [Build disposable runs and mode-specific enforcement](./phase-03-run-isolation.md) | Pending |
| 4 | [Qualify each mode and prove cleanup](./phase-04-qualification.md) | Pending |

## Dependencies and acceptance

Four phases separate vendor eligibility, durable infrastructure, disposable execution and independent acceptance. The register and architecture are separate references so phases share one set of controls. No cross-plan dependencies. Reachability, unknown capabilities and authority must be settled before the affected mode opens.

- Verify the workspace, project, identity and authorization paths independently, including denial cases.
- Build from an empty dedicated account. Prove concurrent isolation, repeatable infrastructure and independent shutdown under fault.
- Require synthetic evidence for all applicable controls including external actions, provider limitations and cross-run cleanup. Quarantine unverified outcomes.

## Documentation and tests

During implementation, use `ak-docs init` in phase 1 and `ak-docs update` before each phase closes. Run `ak-test create` as each testable surface lands and `ak-test update` when accepted contracts change. Follow the [guide checklist](documentation-and-testing.md#documentation-for-each-audience) and [test matrix](documentation-and-testing.md#opentofu-coverage). Require proof of usable guides and repeatable tests for completion. Keep routine checks separate from authorized live runs.

## Red Team Review

**2026-12-24 · All 15 findings incorporated.** The operator accepted 14 high and one medium finding from three reviewers. None were rejected. The [review crosswalk](review.md) links each change to its lab policy, implementation task and [synthetic acceptance test](phase-04-qualification.md#review-acceptance-tests).

The changes cover stop-all during provisioning, delayed writes, independent isolation, restricted workstation and hosted access, and version-level cleanup evidence. Implementation and live verification remain pending.

### Whole-plan consistency sweep

Reread the index and all four phases. Checked all 15 findings across the operating model, AWS binding, controls and tests. Replaced the pending review disposition and reconciled dispatch-only checks, quarantine scope, session limits and purge evidence. No unresolved document contradictions remain. [Deployment prerequisites](decisions.md#unresolved-decisions-and-proof-gates) remain open.

## Validation Log

[Session 1](decisions.md) recorded eight operator decisions on 2026-12-24. They apply to all four phases. The operator subsequently approved all review findings and explicit documentation and test deliverables. The eight scope choices remain unchanged.

### Verification results

Standard tier. Checked 40 selected source and contract mappings, ten per phase, against the [control register](controls.md) and phase tasks. These are documentation checks only. No existing code consumers were present. Live controls remain unverified.

- Phase 1 covers V01–03, V06–11 and V14. Phase 2 covers L01, L04, L09–11, L14–15, R02, R05 and R11.
- Phase 3 covers R03–04, R06–07, R13, V15 and L05–08. Phase 4 covers V16, R09–10, R12, R14–15, L02–03, L12 and L16.
- All 40 mappings were present, with zero missing or ambiguous references. All 36 supplied sources are linked in the research notes. Each of the 15 review items also maps to a numbered qualification case with a pass condition and evidence to retain.

### Whole-plan consistency sweep

Reread this index and [all four phases](#phases). Checked the eight decisions, phase owners, guide handoffs, native test coverage and separation of routine and live checks. No superseded workflow remains. The [review](review.md) records the original gaps and the planned checks that address them.

<!-- slug: daybreak-red-lab -->
