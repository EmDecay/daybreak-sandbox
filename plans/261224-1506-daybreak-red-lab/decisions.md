# Decisions and outstanding verification

The plan includes all three modes. Each has its own release gate. This is a planning record dated 2026-12-24. See [controls](controls.md) for authority and [operating model](operating-model.md) for consequences.

## Validation session 1 · operator decisions

The initial grouped prompt was superseded by the one-question-at-a-time interview. Bold text records the selected option. The other options were considered, not selected.

1. **Scope.** Which operating modes should the first release enable? I’ll document controls and gaps for all three.
   - Analyst-supervised investigations only
   - Supervised investigations plus hosted repository scanning
   - **All three, including autonomous runs with a separate approval gate**
2. **Access.** Which OpenAI access path should the plan target for supervised and autonomous runs? Hosted scans have their own GitHub connection.
   - **Signed-in Codex for supervised work and a dedicated OpenAI API project for autonomy**
   - A dedicated OpenAI API project for both
   - Access is unconfirmed. Design both paths and gate use on approval.
3. **Scope.** What data and destinations should be in scope beyond model access and the hosted GitHub connection?
   - Synthetic internal targets and a synthetic private repository only
   - Also allow authorized internal code and sanitized non-production snapshots imported into the lab
   - **Also plan for explicitly approved remote staging services or external tools**
4. **Retention.** What retention rules should I plan for? The OpenAI API project, hosted scans, signed-in Codex, and your own evidence store have separate settings.
   - Leave vendor retention unconfirmed and require verification. Propose 30 days for redacted lab evidence.
   - Require OpenAI API zero data retention and propose 30 days for redacted lab evidence.
   - **Use standard OpenAI API retention and propose 90 days for redacted lab evidence.**
5. **Capacity.** What initial AWS footprint and concurrency should the design support? You can include a region or cost ceiling in a custom answer.
   - **One new dedicated AWS account with two concurrent analysts, configurable limits and region**
   - One new dedicated AWS account sized for up to ten concurrent analysts
   - Separate AWS accounts per analyst or investigation
6. **Authority.** Who should authorize autonomous runs and have emergency stop authority?
   - An independent security approver authorizes each autonomous run. Analysts can stop their own, security can stop any, and a watchdog stops on control loss.
   - Require separate security and target-owner approval for every autonomous run, with the same stop powers.
   - **Let approved analysts authorize their own runs, with the same stop powers.**
7. **Remote use.** For remote staging or tools, which access should the plan allow? OpenAI restricts Daybreak to approved internal work, so third-party workflows would need separate vendor clearance.
   - **Allow preapproved organization-controlled staging and tools in supervised and autonomous runs. Require a human for each sensitive external action.**
   - Allow organization-controlled remote services in supervised runs only. Keep autonomy internal to the lab.
   - Include third-party services as a separate path gated on explicit vendor and service-owner approval.
8. **Identity.** What is already confirmed about Daybreak access and workforce identity? This determines which approvals and sign-in setup the plan must cover.
   - Assume no approvals or identity infrastructure yet. Include all prerequisites and gate live use.
   - Daybreak Red is approved. Include identity setup and verify workspace, project, and model access.
   - **An existing corporate identity provider is available. Include federation and verify all Daybreak prerequisites.**

The choices separate three identities and approval paths. They shape phase 1 eligibility, phase 2 account and federation, phase 3 runtime routing and phase 4 independent qualification. A human still decides each sensitive external action. The approved operator may be that human. No second approver was selected. Scope changes require fresh authorization.

## Review disposition · 2026-12-24

The operator approved incorporating [all 15 findings](review.md). They refine the lab policies and synthetic qualification, preserving the eight decisions above. The separate autonomous grant remains available to the approved analyst. A responder availability check does not introduce a second approver. These changes authorize planning only.

## Documentation and testing decision · 2026-12-24

The operator accepted explicit `ak-docs init`, `ak-docs update` and `ak-test create` requirements. [The delivery checklist](documentation-and-testing.md) assigns guide owners, module assertions, regression checks, manual verification and completion evidence. The four phases retain their existing dependencies. Approval covers these plan revisions. Deployment and live tests still require their own authorized scope.

## Evidence, time and unsupported assumptions

- Use [Trusted Access, Red for organizations](https://help.openai.com/en/articles/20001734-openai-daybreak-trusted-access-requirements) for eligibility over the broader [program announcement, Access and safeguards](https://openai.com/index/expanding-daybreak-as-the-cyber-defense-window-narrows/). Current rules apply at launch. Recheck the December 14 sign-in rule now and January 30 API deadline ahead of deployment. Follow the more specific [Cyber setup guidance](https://developers.openai.com/api/docs/guides/daybreak) on source IPs. Select WIF plus IP allowlisting at launch. No assumption that existing key authentication satisfies the short-lived rule.
- For [Responses model access](https://developers.openai.com/api/docs/guides/daybreak), send the explicit program for every approved request. Dedicated Cyber models use `daybreak_red`. General-purpose rows use `daybreak_blue` for reduced refusals even where Red approval is required. Exclude the existing-access-only 5.5 Cyber preview due to stated February 1, 2027 retirement. Do not infer model availability from AWS deployment, plugin installation or a successful standard response.
- [Standard API retention](https://developers.openai.com/api/docs/guides/your-data) permits abuse logs, generally up to 30 days with legal and safety exceptions. Responses application state has separate defaults. Propose `store=false` for A where supported and verify endpoint exceptions. This does not confer ZDR. Do not transfer the API setting to S or H. Customer evidence is a separate proposed 90-day redacted record. Document lost forensic detail compared with full transcripts.
- [Codex authentication, Login on headless devices](https://learn.chatgpt.com/docs/auth) describes device code as beta. Verify organization enablement and client behavior. Avoid copying reusable login caches. [Codex WIF](https://developers.openai.com/api/docs/guides/workload-identity-federation) is distinct from API project federation and is not selected. Profile availability, auto-review and audit coverage vary. No claim that a model selection enforces them.
- [Anthropic CVP, Access tiers](https://support.claude.com/en/articles/14604842-cyber-verification-program) names Defense, Red Team and Specialized. Do not equate “Mythos Red” with a verified SKU, entitlement or Daybreak tier. [CVP requirements sections 1–5](https://support.claude.com/en/articles/17202708-cyber-verification-program-security-requirements) apply only to those grants. February 28, 2027 changes Defense authentication and credentials, not OpenAI deadlines. CVP reporting periods, credential lifetimes, seat caps, platform exceptions and retention do not transfer. Claude-specific features and examples in the [comparison](../reports/261224-1506-research-claude.md) are outside implementation.

## Unresolved decisions and proof gates

Under the second validation decision, each adopter owns these deployment gates.
Use the [organization checklist](../../docs/adopter-checklist.md) to record
actual authority and evidence privately. Their status cannot change the
repository’s completion count.

| Owner | Required evidence or choice | Consequence if missing |
|---|---|---|
| Program owner | Actual Blue and Red approvals, permitted internal autonomy and remote scope, compliance evidence, named incident contact and use restrictions | No affected Red use |
| Workspace and repository admins | H preview eligibility, GitHub permissions, cloud setup access, cancellation method, enforceable freeze across editor and admin roles, restricted findings audience, cleanup and retention assurance | No hosted release for unverified scope |
| Endpoint lead | S enterprise controls, transport-only coordinator, restricted SSH and active tunnel shutdown, supported headless sign-in, protected session store, process separation and external stop under fault | No supervised release |
| API owner | Actual model/program, WIF mapping, source IP registration, allowed features, supported stop and alert semantics | No autonomous release |
| IT and platform | IdP protocol, managed device signals, account authority, explicit region, residency, service availability, quotas, independent isolation inventory and proof of host enrollment with metadata disabled | No deployment until selected and verified |
| Service owners | Exact staging/tool endpoints, data handling, downstream destinations, logs, commit-time authorization and revocation ordering, cancellation semantics, retry window and reset mechanism | Keep each unproven route closed |
| Security and finance | Per-run time, request, token, volume and spending ceilings, monitoring objectives, clock tolerance, maximum age of supervision and responder signals, incident coverage | No unbounded jobs. Measure proposed lease values before acceptance. |
| Privacy and security | Approve 90-day evidence schedule, permitted metadata, holds, vendor retention, access and version-level purge checks | No persistent capture or live processing without a policy |
