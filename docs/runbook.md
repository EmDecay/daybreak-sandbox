# First run and incident response

The walkthroughs exercise local decisions on synthetic data. Run them from
the project root after [setup](testing.md). The corresponding deployment
checks require the [organization integrations](architecture.md#implementation-boundaries)
and separate authorization. No live control or emergency endpoint is
configured by this repository.

## Supervised

**Offline check.** Run this from the checkout root.

```sh
uv run --no-cache --locked python -m unittest tests.qualification.test_profile tests.containment.test_boundary
```

Expect the restrictive templates and synthetic channel checks to pass.
Inspect the [managed defaults](../images/agent/codex/config.toml),
[requirements](../images/agent/codex/requirements.toml) and
[SSH denial template](../images/agent/sshd_config). Command networking and
interactive login ship closed. Do not install these templates on a workstation
or a shared SSH server.

**Authorized pilot only**

1. Confirm [signed-in access](access-and-scope.md) and a reviewed
   [scope](../policies/run.schema.json). Check managed workstation signals,
   unique guest and target IDs, approved root, image digest and independent
   emergency inventory. Require a transport-only coordinator. A cannot
   serve as a fallback.
2. The endpoint lead must test the actual
   [managed policy](https://learn.chatgpt.com/docs/enterprise/managed-configuration)
   and [permission profile](https://learn.chatgpt.com/docs/permissions) with
   the selected client, separate non-admin command identity, bubblewrap,
   per-attempt parent login, no command access to its cache or sockets, no
   legacy sandbox overrides and no uncontrolled local or provider tools.
   Supply approved reviewer rules. Auto-review cannot approve sensitive effects.
3. In a denied staging environment allow only independently approved preflight
   checks. Verify host and working directory, denied outside write, permitted
   scratch write only if explicitly scoped, and one allowed and one denied
   health request. Pair the tool records for the directory and request with
   independent gateway, target and session logs. Test the external stop
   before admitting a fresh attempt. End on lock, disconnect, real data or
   lost visibility.

## Autonomous

**Offline check.** Run this from the checkout root.

```sh
uv run --no-cache --locked python -m unittest tests.policy.test_authority tests.containment.test_broker
```

Compare the [authorization transaction](../services/control/ledger.py)
with the [bounded request](../services/runner/broker.py). The missing-consent
test should pass because the request is denied even with an eligible project.

**Authorized pilot only**

1. Require one fresh analyst grant, a reachable responder, a dedicated
   non-default project and approved cost, turn, token, volume and time
   ceilings. Verify broker-only federation, issuer, audience, source IP,
   token lifetime and model eligibility. Check the worker cannot reach
   inference or read a credential. Start with an inert health response.
2. Keep the orchestrator outside the worker. Reserve before every request,
   including nested work. The example builds only a fixed, tool-free request.
   Confirm actual request and response program where available. Stop on
   provider blocks, mid-stream errors or credible alerts. Never retry a
   blocked operation. Optional delayed signals cannot prevent earlier effects.

## Human decisions

Run `uv run --no-cache --locked python -m unittest tests.containment.test_receiver`.
Check that a pending decision blocks work, drift or replay produces no marker
and one approved operation changes it once. For either mode inspect the exact
target, operation, normalized arguments, body, scope digest, role, expiry
and current generation. Never accept instructions embedded in a finding.
Keep monitoring and wall time running while paused. Human approval permits
only the exact pending change. Wait for its commit before dispatching new
work. A successful background response during the pause cannot authorize
another action. Stop on expiry, including after approval. When a receipt is
lost, reconcile the receiver before considering any new work.

## Stop and contain

For H use the [provider freeze](access-and-scope.md#hosted-freeze-and-release).
For S or A, the analyst stops their own attempt, security stops any or all,
and an independent watchdog stops affected attempts on control failure.
Use the authenticated control channel outside the worker. For stop-all close
admission and advance the generation before enumeration. If the controller,
ledger or backend fails, security uses the independent inventory and emergency
role in the approved account and region.

Fence grants and late callbacks. Terminate both ends of the session, close
streams, isolate subnets, revoke broker and tool access, stop compute and
cancel downstream jobs. Verify each outcome independently. An acknowledgment
or expired SSH credential alone cannot prove an existing connection ended.
Retain observers. Escalate missing proof to the incident commander immediately.

After termination verify old grants fail at live issuers, wait at least two
lease lifetimes and the longest approved downstream retry window with healthy
receivers, then compare jobs, sessions, volumes, network resources, versions,
credentials and tenant records to the baseline. Follow [recovery](bootstrap-and-recovery.md).
Keep incomplete attempts quarantined with their address and slot reserved.
Only security can reopen for new attempts after reconciliation.

For cleanup after expiry, retain the original approved scope and timestamp
in the [run inputs](../infra/run/variables.tf). Review a fresh destroy-only
plan for that attempt. Never extend the authorization or reuse a saved
provisioning plan to clear a cleanup error.

## Troubleshoot one attempt

Restrict lookups to the affected run, attempt, principal and incident window.
The following are required operator checks, pending organization integration.

| Symptom | Safe check and expected result | Stop and escalate |
|---|---|---|
| Sign-in denied | IAM compares effective grants and device posture with the approved roster. Only the named user qualifies. | Keep closed and route to the [grant owner](access-and-scope.md#find-the-missing-grant). |
| Unreachable target | Network owner compares enrolled peer and gateway receipt with one fixture health event. | Stop on mismatch or missing receiver proof. Never open general egress. |
| Telemetry gap | Security compares issued challenge, sequence and independent writer receipt. All must be fresh. | Fence immediately on explicit failure. Escalate unconfirmed isolation. |
| Stale approval | Analyst compares arguments, time, identity revision and receiver counter. Expect no new effect. | Stop, preserve the decision and escalate unknown outcomes to the service owner. |
| Locked state | Platform compares lock owner and key with the current authorized operation. | Suspend changes until the owner reconciles. Never force-unlock on elapsed time alone. |
| Failed cleanup | Security compares the protected inventory and provider records. Expect no unapproved residual. | Hold capacity, assign cleanup and retry only idempotent teardown. |
