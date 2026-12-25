---
phase: 3
title: "Model isolated runs and enforce local decisions"
status: completed
priority: P1
effort: ""
dependencies: [2]
---

# Model isolated runs and enforce local decisions

<!-- Updated: Validation Session 2 - separate repository evidence from adopter verification -->

Platform and application maintainers consume the [foundation contract](phase-02-foundation.md)
in a deliberately closed run design for S and A. H keeps a separate provider route.

## Repository acceptance

- [x] Compose [run networking](../../infra/modules/run-network/) and [compute](../../infra/modules/run-compute/) in the [run root](../../infra/run/). Test S-only ingress, A isolation, H rejection, image and address constraints, metadata and volume settings in [native plans](../../infra/run/tests/).
- [x] Provide a [transport-only coordinator policy](../../policies/coordinator.json) and closed [SSH and Codex templates](../../images/agent/). Verify the inert defaults and distinguish them from a qualified client.
- [x] Exercise [origin checks](../../services/gateway/boundary.py), [human decisions and marker commits](../../services/gateway/receiver.py) and [bounded synthetic requests](../../services/runner/broker.py). Reject cross-run access, changed or replayed decisions and continuation after a block.
- [x] Run [containment tests](../../tests/containment/) and [lifecycle checks](../../tests/qualification/test_safety.py) for deterministic commit ordering, control loss, quarantine, restart, capacity and peer isolation.
- [x] Document [hosted review](../../docs/hosted-scans.md), [S/A walkthroughs and stop](../../docs/runbook.md) and [extension without widening peer access](../../docs/architecture.md#extend-without-widening-a-peer).

## Enforcement at both ends of each connection

Adopters supply [runtime integrations](../../docs/adopter-checklist.md#runtime-integrations-for-s-and-a),
including signed images, launchers, real transport and gateway enforcement,
credential isolation, remote receivers and emergency termination. A local
marker transaction demonstrates the [commit rule](operating-model.md#action-commit-rule)
only within its own transaction boundary.

## Verification and rollback

Run the containment, qualification and run plan suites. Withhold any template
that opens an unapproved path or treats local success as authority for a real
service. See the [offline evidence](plan.md#validation-log).
