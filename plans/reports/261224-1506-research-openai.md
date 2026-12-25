# OpenAI source findings

The 17 OpenAI links in the [supplied index](../../reference-docs/Agent-Containment-Lab-References.md) were reachable on 2026-12-24. The supervised reference, program requirements and product instructions answer different questions. The [control register](../261224-1506-daybreak-red-lab/controls.md) applies these findings. Supplemental first-party links address authentication and runtime semantics.

## Governance

| Source and section | Finding |
|---|---|
| [Trusted Access, Blue for organizations, Red for organizations and FAQ](https://help.openai.com/en/articles/20001734-openai-daybreak-trusted-access-requirements) | Eligibility, posture, incident duties, authentication, API conditions and conditional PSP rules are distinct. See V01–14. A plugin installation cannot confer Red. |
| [Team setup, Before you begin, Set up ChatGPT and Codex access, Set up API project access](https://help.openai.com/en/articles/20001531-openai-daybreak-set-up-access-for-your-team) | Red is invitation-only. Access starts disabled. Verify actual direct and group grants on the workspace and check a non-default API project independently. Allow for propagation and check again. |
| [Migration, Introducing Daybreak access controls and FAQs](https://help.openai.com/en/articles/20001532-openai-daybreak-migration-org-consolidation-guide) | User-level and project-level grants have different reach. Keep approved internal work separate. Moving an organization does not transfer old project credentials. No migration assumed. |
| [Program announcement, Access and safeguards](https://openai.com/index/expanding-daybreak-as-the-cyber-defense-window-narrows/) | August 10, 2026 context on differentiated access and oversight. Use the specific requirements page for current eligibility. |
| [Responses guide, Daybreak model access and Set up Cyber models](https://developers.openai.com/api/docs/guides/daybreak) | Confirm the model, program value and approval separately. Confirm any WIF-only exception with the account team. |
| [WIF, How it works and Use workload identity with Codex](https://developers.openai.com/api/docs/guides/workload-identity-federation) | Workspace principals and API project service accounts are distinct mappings. Codex federation requires beta enablement. |
| [Data controls, Storage requirements and retention controls per endpoint](https://developers.openai.com/api/docs/guides/your-data) and [PSP, Models that require PSP](https://developers.openai.com/api/docs/guides/private-safety-processing) | Distinguish application state, abuse logs and customer-controlled encrypted safety records. Standard API retention is selected. Confirm any future change before processing. |

## Execution and review

| Source and section | Finding |
|---|---|
| [Deployment guide, introduction](https://openai.com/business/learn/deploying-daybreak-red/) and [reference PDF, pp.3–5 architecture and controls, pp.6–9 setup, preflight, supervision and exit](https://cdn.openai.com/pdf/49112a33-7dc9-4fa7-89ea-095a57552ed2/supervised-investigations-with-daybreak-red-a-reference-architecture.pdf) | The November 19 page links a November 9 supervised example. The analyst controls a remote Codex VM from a workstation. Independent network controls, external logs and human oversight remain essential. The optional walkthrough on pp.10–11 is unnecessary for containment acceptance. |
| [Recommended configuration, Isolate the environment through Before you start](https://learn.chatgpt.com/docs/cyber-safety/recommended-configuration) | Higher-risk guidance covers per-attempt isolation, authorization, brokers, review, independent monitoring, shutdown and cleanup. Trusted Access alone cannot enforce the engagement. |
| [Defense Factory setup, Open Daybreak and connect GitHub, Choose how to scan, Scan your local checkout](https://learn.chatgpt.com/docs/security/setup) | Cloud scans require each initiator’s own connection. Repository scope and recurrence are separate. Local results stay on-device but relevant code or prompts can reach the model. Pausing continuous settings is not evidence of cancellation. |
| [Sandbox Agents, introduction and Handle secrets and credentials](https://developers.openai.com/api/docs/guides/agents/sandboxes) | Separate trusted loop and execution. Resume and snapshot options conflict with fresh attempts unless separately requalified. |
| [Sandbox security, Restrict network access, Separate credentials and Broker third-party access](https://developers.openai.com/api/docs/guides/agents-api/environments/security) | Executor MCP connections originate in the environment. Remote MCP in the Agents API originates at OpenAI. A self-hosted operator supplies its own trusted broker. |
| [Self-hosted sandboxes, How the connection works, Network access and Authentication](https://developers.openai.com/api/docs/guides/agents-api/environments/self-hosted) | In this alternative OpenAI operates the harness. The executor connects outward via HTTPS and WebSocket and uses a restricted environment credential. It is distinct from the application credential. These endpoints do not belong on the selected worker’s allowlist. |
| [Permissions, Define and select a profile and Configuration spec](https://learn.chatgpt.com/docs/permissions) | Verify supported profiles, actual write roots, proxy activation and managed policy. Local command settings do not cover all other execution surfaces. |
| [Auto-review, When it triggers and Denials and failure behavior](https://learn.chatgpt.com/docs/sandboxing/auto-review) | Eligible approval requests can be denied or time out. Already permitted operations often skip review. Independent human authorization remains necessary for sensitive actions. |
| [Guardrails and human review, Approval lifecycle and Workflow boundaries matter](https://developers.openai.com/api/docs/guides/agents/guardrails-approvals) | A custom harness owns interruptions and resumed execution. Validate each tool and nested effect at the point of use. |
| [Designing agents to resist prompt injection, How this informs our defenses in ChatGPT](https://openai.com/index/designing-agents-to-resist-prompt-injection/) | Reduce what untrusted input can cause. Restrict recipients and effects even if detection fails. |

## Evidence

| Source and section | Finding |
|---|---|
| [Security cookbook, Monitor Codex activity](https://learn.chatgpt.com/docs/enterprise/security-cookbook) | Correlate telemetry, managed hooks, gateway logs and available compliance events. Document command, content and packet coverage gaps. Keep independent logging even during client rollback. |
| [Misalignment monitoring, Request coverage, Handle a stopped request and Receive project safety alerts](https://developers.openai.com/api/docs/guides/safety-checks/misalignment-monitoring) | Automatic interruption depends on API and context. A webhook does not enable stopping. Late alerts cannot reverse completed work. Preserve safe IDs, stop downstream dispatch on block and review before a new attempt. |

## Unresolved questions

Live account entitlements, client compatibility, provider evidence and precise endpoint sets require verification. See the [decision register](../261224-1506-daybreak-red-lab/decisions.md).
