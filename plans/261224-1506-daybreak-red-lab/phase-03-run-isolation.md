---
phase: 3
title: "Build disposable runs and mode-specific enforcement"
status: pending
priority: P1
effort: "15d"
dependencies: [2]
---

# Build disposable runs and mode-specific enforcement

<!-- Updated: Validation Session 1 - three modes, identity, operator authority, remote scope and retention -->

## Goal

Implement the [connection and lifecycle contracts](operating-model.md) against [foundation outputs](phase-02-foundation.md). Use one cloud run root for S and A. H has a separate administrator procedure and evidence intake.

## Implementation tasks

- [ ] Platform builds `infra/run/`, `infra/modules/{run-network,run-compute}/` and `images/{agent,target,gate}/`. Pin and verify images, isolate every attempt, enroll hosts without reusable secrets, enable delete-on-termination and record all resource IDs. Deny execution until provisioning, lease and logging checks pass. Reconcile partial creates against actual account inventory.
- [ ] Application lead implements `services/gateway/` and `services/runner/`. Enforce per-origin egress and short-lived brokered identities. Run-specific worker channels can take only assigned tasks. Validate typed tools and downstream scope, human decisions, budgets and live leases. Reject unknown or replayed actions. Bind broker access to fixed egress. Deny inference from A workers and from S child commands.
- [ ] Endpoint lead builds `images/agent/codex/` managed settings. Reproduce [PDF steps 1–4, pp.6–7](https://cdn.openai.com/pdf/49112a33-7dc9-4fa7-89ea-095a57552ed2/supervised-investigations-with-daybreak-red-a-reference-architecture.pdf#page=6) with Linux bubblewrap, ephemeral SSH trust, named signed-in workspace, managed `requirements.toml`, selected `default_permissions`, narrow filesystem roots, `features.network_proxy`, `on-request` and `auto_review`. Allow a private destination only after explicit scope approval. Disable Full Access, unrelated MCP, cloud and browser surfaces. Protect parent login/cache and configure independent OTLP, hook and target logs.
- [ ] Application lead implements A in `services/runner/`. Separate self-authorization and policy from orchestration. Use project-bound WIF and a minimal Responses request. Enforce the selected program, cap parallel tool calls and reservations, reject unapproved tool or URL inputs, and handle mid-stream blocks. No automated retry or continuation after stop.
- [ ] Security wires `services/monitor/` and `services/control/` to independent cut-off, issuer and remote cancellation, local supervisor expiry, cloud termination and idempotent cleanup. A stop epoch dominates pending grants, restarts and late callbacks. Detect account-wide loss and stop all affected runs. Preserve evidence without preserving a usable environment.
- [ ] Workspace admin runs `ak-docs update` to publish `docs/hosted-scans.md` for H consent, personal connection, one-time and recurring options, pause and cancellation verification, restricted review, individual release, effective-role freeze tests and controlled disconnection under the [phase 1 policy](phase-01-start.md). Keep H independent of S/A networking.

- [ ] Platform lead uses `ak-test create` for `infra/run/tests/` and the run-network and run-compute modules. Cover S/A differences and H rejection, address constraints, image selection, metadata, ingress, network paths and volume lifecycle per the [OpenTofu matrix](documentation-and-testing.md#opentofu-coverage). Wire the suite into the routine entry point with explicit `command = plan`.
- [ ] Application lead uses `ak-test create` in `tests/containment/` to automate the [qualification scenarios](phase-04-qualification.md) that can be proven through service and gateway interfaces. Coordinate concurrent operations deterministically. Record live and human checks separately. Use `ak-test update` for accepted changes to existing contracts and rerun affected callers.
- [ ] Operations and platform leads run `ak-docs update` on the index, architecture, testing guide and `docs/runbook.md`. Document synthetic first runs, troubleshooting and emergency stops for S and A. Trace every implemented module to its consumers and tests. Show how to increase capacity or approve another internal destination without broadening peer access.

<!-- Review findings 3, 5, 6, 7, 12 applied -->
### Enforcement at both ends of each connection

- [ ] Endpoint lead defines a managed, transport-only coordinator profile in `policies/` and a restricted server profile in `images/agent/`. Deny agent-directed workstation tools, local model calls and file access. Deny alternate SSH sessions, general commands, subsystems and forwarding on the server. Remove setup access first. Test both endpoints and independent termination of an established tunnel before opening S.
- [ ] Application and service owners use one action classifier for the local test app and remote tools. Implement the [commit rule](operating-model.md#action-commit-rule) at each receiver, including queued work. Require the original digest, one-use approval, operation ID, expiry and current generations at the point of effect. Block unsupported mutations. Quarantine uncertain outcomes without retry.
- [ ] Platform owner persists slot and CIDR reservations through quarantine, including partial provisioning, restart and unrelated replacement requests. Release them only after security reconciles cloud inventory, jobs, sessions and remote effects. Prove two simultaneous runs cannot become three during cleanup.

## Verification and rollback

Record [completion evidence](documentation-and-testing.md#completion-evidence). Repeat the [phase 2 root checks](phase-02-foundation.md#verification-and-rollback) for `infra/run/` and run the narrow per-mode tests before concurrent use. Demonstrate L02–10, L12–16 and R01–15 with inert fixtures. Verify actual endpoint and parent-process isolation, backend separation, scoped gateway behavior and out-of-band stop. If client features conflict with confinement, provider controls lack evidence, or a service cannot cancel downstream jobs, disable the affected path and replan that integration. On failure revoke, isolate and verify destruction. Quarantine if evidence is incomplete. Do not broaden access to make a check work.
