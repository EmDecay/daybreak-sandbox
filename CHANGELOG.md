# Changelog

Changes that affect adopters and contributors are recorded here. Entries
under **Unreleased** describe work awaiting a release.

## Unreleased

No changes yet.

## [v0.1.0](https://github.com/EmDecay/daybreak-sandbox/releases/tag/v0.1.0) — 2026-12-24

Initial release of Daybreak Sandbox. All three workflows ship disabled.

### Added

- A containment reference for hosted repository scans, supervised Codex
  investigations and bounded autonomous runs.
- Local Python examples for grant checks, human approvals, lease expiry,
  emergency stops, quarantine and cleanup.
- OpenTofu definitions for AWS state storage, shared controls and disposable
  run environments, with plan-only tests using synthetic inputs.
- [GitHub Actions validation](docs/testing.md#pull-request-checks) for branch
  pushes and pull requests, without cloud credentials or deployment steps.
- [Setup templates](docs/setup.md), [operator procedures](docs/runbook.md)
  and a [private adoption checklist](docs/adopter-checklist.md) that separates
  local verification from deployment approval.

### Fixed

- Expired run inputs now allow a cleanup plan while still blocking provisioning.
- A successful background result no longer interrupts a pending human decision.
  Dispatch stays paused through the approved action’s commit or expiry.

### Deployment notes

The reference includes no production images or running control service.
Review the [integration requirements](docs/architecture.md#implementation-boundaries)
before planning an installation.
