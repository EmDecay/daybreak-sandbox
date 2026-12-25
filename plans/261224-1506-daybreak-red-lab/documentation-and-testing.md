# Documentation and test requirements for implementation

The [four phases](plan.md) track portable repository deliverables. Maintainers
verify the guides, examples, local services and synthetic plan assertions.
Organizations use the [adopter checklist](../../docs/adopter-checklist.md)
for deployment, operator walkthroughs and live proof. The [control register](controls.md)
and [review cases](phase-04-qualification.md#review-acceptance-tests) apply to
each installation according to its selected modes.

## Documentation for each audience

Maintainers supply the procedures and verify them against repository artifacts.
Tests requiring actual operators, provider accounts, deployed infrastructure
or restricted records belong to the adopting organization.

Use `ak-docs init` in phase 1 to establish navigation and document the first verified access and policy contracts. As each capability lands, use `ak-docs update` before closing its phase. Keep one owner per topic. Incorporate the following sections into the indicated guides and link directly to the policies, module declarations, scripts and tests that implement them. Add no empty guides or links to future paths.

| Guide | Owner and readers | Required content and proof |
|---|---|---|
| `docs/README.md` | Program owner for all readers | Give analysts, operators, maintainers and reviewers a starting point. Distinguish hosted scans, supervised investigations and autonomous runs. Link to eligibility, first use, stop, recovery and testing as those procedures become available. A new reader can find the right workflow without consulting the plans directory. |
| [Setup](../../docs/setup.md) and [adoption](../../docs/adoption.md) | Platform and IAM leads | Verify copy commands, credential locations, field names, negative placeholder checks and example inputs against root declarations. |
| [Adopter checklist](../../docs/adopter-checklist.md) | Organization release owners | Preserve independent mode decisions and every applicable drill. Publish an unchecked template. Store real outcomes privately. |
| `docs/access-and-scope.md` | IAM lead for admins and analysts | Cover managed device and federation prerequisites, workspace versus project grants, onboarding and offboarding, permitted data and destinations, human decisions and escalation. A test user can identify a missing grant and its owner. Verify revocation against active work. |
| `docs/architecture.md` | Platform lead for maintainers and security | Explain the boundaries and trade-offs behind the three modes. Include a reviewed diagram of traffic origins, trust, evidence and shutdown paths. Link the three roots and six modules to their input validations, outputs, consumers and state lifetimes. Show how to change capacity and admit a new organization-controlled destination without expanding unrelated routes. Verify against plans, effective permissions and the extension drill. |
| `docs/bootstrap-and-recovery.md` | Platform lead for administrators | Cover empty-account prerequisites, region selection, identity, state migration and recovery, deployment order, rollback, teardown exclusions, quota checks and orphan reconciliation. Explain fixed and per-run cost drivers, budget checks and where to verify actual spend. An operator must identify the intended account and recover an isolated test state without touching a peer or retained evidence. |
| `docs/hosted-scans.md` | Workspace owner for repository teams | Cover personal connection, repository consent, audience, scan choice, recurring grants, cancellation limits, provider escalation and reviewed release. Verify a synthetic scan or correctly identify its blocking prerequisite. |
| `docs/runbook.md` | Operations lead for analysts and responders | Give separate first-run walkthroughs for S and A using synthetic fixtures. Include preflight, scope, per-run self-authorization, sensitive action review, stop, quarantine and cleanup checks. Cover sign-in denial, unreachable target, telemetry loss, stale approval, locked state and failed cleanup. For each symptom give a safe diagnostic, expected observation, stop condition and escalation owner. |
| `docs/evidence-and-release.md` | Security and privacy leads for reviewers | Cover evidence correlation, redaction, access, holds, expiry by version, residual uncertainty and independent release criteria. A reviewer traces a synthetic failure through containment and cleanup and can identify what remains unknown. |
| `docs/testing.md` | Test owner for contributors and maintainers | Link the test entry points and coverage map. Explain prerequisites, provider reads, permissions, isolation, cost exposure, expected failures, safe reruns, evidence and cleanup. A second maintainer can select a single case, run the routine suite and recognize when live verification is still required. |

For operational lookups, record when to use the route, scope, source, minimum role, bounded lookup, expected confirmation and fallback. Keep sensitive locators in the approved restricted system. Never copy credentials, raw state, private results or runtime inventories into guides. Put run-specific evidence in the approved evidence store. Verify every changed link and example against source, CLI help, test output or authorized live observations. Record unverified routes and their owners explicitly. A walkthrough with missing proof cannot qualify its mode.

## Coverage and ownership

Use `ak-test create` for each new implementation surface. Inspect existing tests and reuse a working runner. Maintain a coverage map under `tests/` linking each applicable control and review case to its owner, source contract, failure to catch, fixture, test or manual procedure, environment and required evidence. Keep mappings out of production code. Allow many controls to share a test when it observes every claimed outcome. For vendor approvals, console-only behavior and human reviews, name the verifier and required receipt. Automated policy checks alone cannot establish those facts.

For an accepted behavior change use `ak-test update`. Exercise existing checks before changing expectations. Verify a representative negative case fails for the intended reason in an isolated fixture where safe. A provider error cannot satisfy an input-validation assertion. Never relax an invariant to obtain a pass.

### OpenTofu coverage

Platform engineering owns native `*.tftest.hcl` cases in each root’s `tests/` directory. Exercise child modules directly for isolated contracts and through the composing root for wiring. Use the smallest check that can observe the result. If a value is unknown at plan time, move that assertion to an authorized integration test and record the gap until run.

| Root or module | Routine plan assertions on synthetic inputs | Separate proof with real authorized infrastructure |
|---|---|---|
| `bootstrap` | Reject missing account or invalid backend inputs. Require private, encrypted, versioned state storage and scoped access. | Test lock contention, recovery of an isolated state version and denied sibling access. Keep the active backend outside disposable teardown. |
| `foundation` | Reject invalid region, address and capacity inputs. Check the minimal published contract, independent audit destination and explicit dependencies. | Verify account guard, permitted region, fresh deployment and a second plan with no unintended changes. |
| `identity` | Inspect trust conditions and permitted roles. Reject unintended grants to workers or analysts. | Prove effective allow and deny decisions for analyst, peer, deployment and emergency identities. |
| `control-network` | Verify explicit private routes, approved egress boundaries and endpoint restrictions. | Check observed source addresses and denied destinations against independent receivers. |
| `evidence` | Verify distinct encryption and retention settings, versioning, restricted readers and no worker delete or bypass grant. | Test write-only ingestion, denied tampering, version expiry and holds. |
| `control-services` | Check separate monitor identity, emergency authority, protected inventory and rejection of absent limits. | Exercise control-plane loss, enrollment and stop-all during provisioning. |
| `run` | Exercise S and A configurations. Reject hosted mode, missing owner, malformed run ID and invalid expiry. Check distinct run inputs and authorized foundation outputs. | Run simultaneous attempts with separate state keys. Change or destroy one and verify the peer is unchanged. |
| `run-network` | Reject public or unapproved paths, default internet routes and unrestricted outbound rules. Verify supervised ingress is absent for A. | Test actual DNS, IPv4 and IPv6 denial paths, target reachability and established-session cutoff. |
| `run-compute` | Check metadata disabled, no worker or target instance profile, private addressing, encrypted volumes, deletion settings and approved images. | Verify effective settings, credential isolation, process termination and absence of residual storage. |

### Execution and regression rules

1. **Routine checks.** Provide a repeatable repository entry point that fails on missing expected suites, zero selected cases or a failed command. Verify formatting from the repository root with `tofu fmt -check -recursive infra`. Use isolated working directories and reviewed provider locks. Run `tofu init -backend=false` and [`tofu validate`](https://opentofu.org/docs/cli/commands/validate/) for each applicable root, then the relevant policy, service and native plan tests. Keep bootstrap initialization for testing separate from migrating a real backend.
2. **Plan safety.** [OpenTofu test, run blocks and filtering](https://opentofu.org/docs/cli/commands/test/) documents that the default command is `apply`. Require explicit `command = plan` in every routine run block. Select only reviewed files using `-filter` from the corresponding root. Reject omitted commands, apply runs and unreviewed test files before invocation. Enforce read-only provider permissions, including in automation. Plan tests may still query AWS. Report unavailable credentials as blocked. Use `assert` for known planned properties and `expect_failures` for specific validation conditions. Verify the routine entry point refuses a deliberately misclassified file before contacting AWS.
3. **Service checks.** Test admission, grant expiry, action authorization, limits and redaction at the policy or service layer. Use deterministic synchronization for stop, approval and cleanup races. Adopters then check the real broker, gateway and supervisor interfaces with isolated synthetic data. Reuse the [qualification drills](phase-04-qualification.md) for end-to-end behavior. Do not count static inspection as proof of a live control.
4. **Live checks.** Use a separate explicit entry point outside default test discovery. Require authorized scope, account and region checks, a capped budget and duration, dedicated test identity, unique ownership tags and isolated state. Start from a reviewed plan. Verify outcomes independently and always run scoped cleanup, including on interruption. Compare final inventory to the baseline and planned retained assets. Quarantine unknowns and assign cleanup before closing. Never destroy shared state, audit keys or evidence to make a test pass.
5. **When to run.** Run the smallest affected check first. On changes to shared contracts, include every consuming root and affected mode. Run the full routine entry point before release and make it usable in CI without automatic live deployment. Requalify affected live boundaries after material changes. Run heavy work through `ak host gate --` in this workspace. No CI provider is assumed.

## Completion evidence

**Repository completion.** Before marking a phase complete, its owner records changed guides and checked examples, tests added or reused, source revision or digest, tool versions, scope, pass/fail/blocked results, unresolved gaps and cleanup status. Include the reason for each manual or inapplicable case. Keep only approved redacted evidence. Preserve original failures alongside reruns. If a required offline check cannot run, leave its repository task open. Use the routine column of the OpenTofu matrix for repository acceptance. Require the live entry point to stay separate and reject invalid permits before contacting adapters.

**Installation acceptance.** The organization owns the real-infrastructure column, live checks, external observations and human sign-offs. Keep these open until demonstrated for the installation. Withhold release on missing or failed evidence and requalify affected modes after a material change. No repository milestone authorizes live use.
