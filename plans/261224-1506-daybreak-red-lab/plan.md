---
title: "Daybreak Red containment lab"
description: "Deliver the open source containment reference independently of each organization’s deployment and release decisions."
status: completed
priority: P1
effort: ""
tags: [infra, auth, security]
blockedBy: []
blocks: []
created: 2026-12-24
---

# Daybreak Red containment lab

## Overview

Deliver the open source containment reference independently of each organization’s deployment and release decisions.
Start with the [guide index](../../docs/README.md) and [configuration guide](../../docs/setup.md).
All three modes ship closed. No organization, installation or live use is approved by this plan.

## Phases

| # | Repository deliverable | Status |
|---|---|---|
| 1 | [Define portable grants and admission policy](./phase-01-start.md) | Completed |
| 2 | [Model the foundation and independent controls](./phase-02-foundation.md) | Completed |
| 3 | [Model isolated runs and enforce local decisions](./phase-03-run-isolation.md) | Completed |
| 4 | [Verify the reference and publish qualification procedures](./phase-04-qualification.md) | Completed |

## Dependencies and acceptance

The phases build on one another in order. There are no cross-plan dependencies.
Repository completion requires checked portable artifacts, usable guides,
closed defaults, reproducible synthetic tests and explicit integration boundaries.
See the [validation log](#validation-log)
and [documentation and test requirements](documentation-and-testing.md).

Each organization copies the [adopter checklist](../../docs/adopter-checklist.md)
privately and qualifies H, S and A separately. Deployment, entitlements, real
adapters, provider settings, fault drills and human sign-off belong there.
An H-only adopter can omit AWS. Adding S or A requires foundation evidence
and a new mode decision without changing H approval. Missing proof keeps the
affected path closed. Each sensitive external action still requires a human.

## Design and installation references

- [Decisions and outstanding deployment gates](decisions.md)
- [Control register](controls.md) and [coverage map](../../tests/coverage.csv)
- [Operating model](operating-model.md) and [AWS design](aws-opentofu.md)

**Historical installation estimate.** Estimate 54 engineering days for a first qualified
installation, up from 38. Allow two extra days for grant mapping and onboarding,
four for root and module tests and recovery, five for runtime fault coverage
and operational guides, and five for manual drills, independent walkthroughs
and reruns. This planning estimate assumes one account, two analysts, one
supported SAML provider and available service owners. Exclude procurement,
vendor waiting time, retention observation windows and any redesign if host
enrollment or provider controls prove infeasible.

The original phase estimates of 7, 14, 20 and 13 days included deployment work.
They do not estimate remaining repository effort.

## Red Team Review

The operator accepted [all 15 findings](review.md). The [numbered procedures](phase-04-qualification.md#review-acceptance-tests)
retain the original pass conditions. Live outcomes remain unverified.

## Validation Log

**Session 1.** The [eight decisions](decisions.md) and original review covered
40 source mappings across the four phases. This was a design review only.

**Session 2.** The operator requested separate adopter responsibilities and
explicit configuration guidance. The original 62 mixed tasks were regrouped
into 19 repository criteria and a private deployment checklist. No live item
was marked passed. The source fingerprint matched the earlier report.
An independent offline rerun passed the single denied-grant example, 54 Python
tests and 46 native plans without tenant credentials. Private setup examples
were checked in a temporary directory for all three modes and all 31 root inputs.

**Pre-publication review.** The original tests missed two approval races and
an expired input that prevented planning teardown. Regression tests now cover
completion during a pause, expiry through restart and blocking after approval.
A local destroy-only plan accepted the original expired input while a normal
plan rejected it. A clean copy of the publication files passed 59 Python tests
and 46 native plans with Python 3.13 and OpenTofu 1.13.13. The workflow passed
local linting. These results establish neither hosted CI execution nor live
deployment readiness. Keep detailed run logs and journals private.

### Whole-plan consistency sweep

The index and four phase files preserve the dependency order, review anchors
and coverage references. The [organization checklist](../../docs/adopter-checklist.md)
keeps all 15 review decisions open and maintains separate release records.

<!-- slug: daybreak-red-lab -->
