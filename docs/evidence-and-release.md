# Evidence and release

Security owns the release decision with the relevant access, platform,
service and privacy owners. Every mode starts closed. The
[coverage map](../tests/coverage.csv) identifies the owner, required fixture,
partial offline checks and restricted receipt for every control and review
case. Entries in the contract column identify the source file and row or
section. Paths are relative to the map. A listed check does not attest to a
vendor control. Comparison rows describe borrowed design ideas only.

## Trace a denied operation

Run `uv run --no-cache --locked python -m unittest tests.containment.test_receiver.ReceiverTests.test_stop_wins -v`.
The fixture stages an approved marker, stops the attempt through an independent
connection and delivers the delayed write. Expect an inactive decision and
zero effects. Follow the [receiver](../services/gateway/receiver.py) to the
[ledger](../services/control/ledger.py). The [cleanup drill](../tests/qualification/test_safety.py)
checks the separate requirement to retain a slot until reconciliation.

For a live drill, correlate the authorization, gateway, receiver, identity,
monitor and cleanup records by run, attempt, policy and image revisions,
UTC interval, principal reference and unique event IDs. Include an operation
reference, decision, approver, observed effect count, sanitized inventory
difference, disposition and reviewer. Verify sequence continuity and durable
delivery. An absence of records is inconclusive. Compare OTLP and hooks with
independent target logs and available provider records. Record missing sources,
including any gaps in command visibility.

## Protect the record

- The [local writer](../services/evidence/records.py) demonstrates field
  selection only. Use an independent authenticated collector for real records.
  Redact before persistence and reject unknown fields. Never retain prompts,
  untrusted payloads, tokens, raw repository data or plans. A hash of a
  predictable identity can be linkable. Use an approved opaque mapping.
- **Hosted only.** Use your approved restricted evidence store. Require
  independent readers, tamper protection, retention and version-level hold
  and expiry evidence there. Separately obtain provider confirmation for
  hosted artifacts. You can do this without deploying the AWS foundation.
- **AWS installations.** Isolate the [evidence key and bucket](../infra/modules/evidence/)
  from the runtime, operator and state roles. Verify a conditional new-object write,
  denied overwrite, denied analyst read and denied deletion. Verify authorized
  reader access by version. Independent key administrators and hold authority
  must be identified before deployment.
- Obtain privacy approval for the proposed 90-day evidence period, separate
  audit and network log lifetimes, residency, exceptions and hold releases.
  The management trail has no automatic expiry here. Confirm H and S vendor
  policies separately. Standard API retention and a request to disable stored
  application state do not establish zero retention. Omitting transcripts
  reduces exposure and limits retrospective reconstruction.
- Follow the [version and hold drill](bootstrap-and-recovery.md#rollback-and-orphan-checks).
  Account for every version including older writes, held versions and delete
  markers. Compare complete inventories after lifecycle processing. Preserve
  the original hold decisions. Investigate every missing or overdue version.

## Decide independently

For each mode, record the deployed revision, authority, expected and observed
result, reviewer, restrictions, expiry and references to the protected
receipts. Require explicit reasons for inapplicable cases. Keep failures and
reruns together. Verify role removal during active work and during a pending
approval. For H, verify the [provider freeze](hosted-scans.md#verify-a-freeze).
For S and A, prove independent stop during launch, delayed responses and
controller loss while an unaffected peer remains healthy.

- **H** requires provider-confirmed scope, coverage, protected audience,
  freeze across effective roles, cancellation, isolation and retention.
  A reviewer authorizes each artifact and recipient individually.
- **S** requires real managed-client preflight, parent and command separation,
  verified host binding, active supervision and independent session closure.
- **A** requires separate human consent, project-bound broker identity,
  responder coverage, bounded dispatch, deny-on-block behavior and no direct
  model path from workers.

For S and A, measure lease expiry within 15 seconds of challenge issuance and
last traffic within 20 seconds of fault injection using independent clocks.
Include established connections, the live tunnel for S and any remote side effects.
Run two attempts concurrently, quarantine one, verify the peer and rejection
of a third, then prove cleanup before admitting a fresh replacement with no
prior authority or markers. Test interruption and partial provisioning too.
No local test establishes these deployment properties. Withhold release on
unknowns. Requalify affected modes after any material change.
