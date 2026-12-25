---
title: Daybreak Red containment planning
date: 2026-12-24
summary: "Separated hosted scanning, supervised Codex and autonomous API work into three independently testable release decisions."
---

# Daybreak Red containment planning

## Outcome

The plan in [Daybreak Red containment lab](../261224-1506-daybreak-red-lab/plan.md) maps the vendor sources to a greenfield design and synthetic qualification. No infrastructure was deployed.

## Decisions

The operator chose an existing corporate identity provider, one new AWS account, two concurrent analysts, signed-in Codex, a separate API project and analyst self-authorization. Sensitive external actions still require individual human decisions. Standard API retention and a proposed 90-day redacted lab record have separate scopes.

## Implementation handoff

The operator approved explicit documentation and suite creation during implementation. The [delivery checklist](../261224-1506-daybreak-red-lab/documentation-and-testing.md) separates routine checks from live AWS qualification and gives each guide a reader and verification task. These deliverables are still pending.

## Verification

The reference index contained 36 links. The register separates access conditions, recommendations and local controls. Independent reviews identified risks in shutdown, session handling, evidence expiry and hosted controls. The operator approved all 15 findings. Each now links to its implementation phase and a separate synthetic test in the [review record](../261224-1506-daybreak-red-lab/review.md). Account access, runtime support and real cleanup remain to be tested.

> Historical work record — not durable authority. Prefer docs/specs/ADRs for current decisions.
