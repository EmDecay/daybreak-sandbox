# Daybreak containment lab

This is an open source reference architecture for internal, authorized work.
You can exercise the policy, shutdown and cleanup logic locally, then inspect
the AWS design using synthetic OpenTofu plans. **All modes ship closed.**
No account, customer data, API key or Daybreak entitlement is needed for
the [offline checks](testing.md).

## Start here

| Goal | First step | Expected outcome |
|---|---|---|
| Evaluate without credentials | [Run one policy test](testing.md#first-check). | The test passes because a missing personal grant is denied. |
| Prepare a private installation | [Copy the configuration templates](setup.md) and choose H, S or A. | You have local settings to validate. No service starts. |
| Decide whether to deploy | Review [what your team must integrate](architecture.md#implementation-boundaries) and the [release checklist](adopter-checklist.md). | Each mode has its own owner, evidence and decision. |

The examples do not include a running control service or production images.
A successful local check cannot authorize a deployment.

## Choose a workflow

| If you need to… | Start here | Who can stop the work |
|---|---|---|
| Review a private repository in the provider’s cloud (H) | [Hosted scans](hosted-scans.md) | The initiator requests cancellation. Security and workspace administrators [freeze triggers](access-and-scope.md#hosted-freeze-and-release). |
| Supervise signed-in Codex from a managed workstation (S) | [Supervised first run](runbook.md#supervised) | The analyst, security or an independent monitor |
| Authorize one bounded attempt in a dedicated API project (A) | [Autonomous first run](runbook.md#autonomous) | The analyst, security or an independent monitor |

If you are missing a grant, use the [owner lookup](access-and-scope.md#find-the-missing-grant).
If you lose visibility into work, follow [stop and containment](runbook.md#stop-and-contain).

## Adopt or review the design

Use the [organization checklist](adopter-checklist.md) to track deployment,
required tests and each mode’s release decision in your private system.

- **Program and identity owners** can [replace the example grants](adoption.md)
  and [check effective access and offboarding](access-and-scope.md).
- **Platform administrators** can inspect [boundaries and module contracts](architecture.md)
  and [prepare a dedicated account and recovery procedure](bootstrap-and-recovery.md).
- **Maintainers** can [run one case or the routine suite](testing.md) and
  [trace controls to checks and outstanding evidence](../tests/coverage.csv).
- **Security and privacy reviewers** decide [what evidence permits release](evidence-and-release.md).

The [OpenAI supervised reference architecture](https://cdn.openai.com/pdf/49112a33-7dc9-4fa7-89ea-095a57552ed2/supervised-investigations-with-daybreak-red-a-reference-architecture.pdf)
informs S. The AWS implementation choices, separate hosted workflow and
customer-operated autonomous controls are lab design decisions. Each organization
must verify its own authority and qualify each integration separately.
