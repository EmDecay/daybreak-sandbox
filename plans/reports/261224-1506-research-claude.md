# Anthropic guidance applied to containment

Reviewed 19 linked Anthropic sources on 2026-12-24. All were reachable. The transferable ideas are isolation, independent limits, separate controls on model-originated traffic and proof of shutdown. No Claude integration is planned. [The register](../261224-1506-daybreak-red-lab/controls.md) classifies C01–04 as comparative recommendations. Product descriptions below create no OpenAI requirements.

## Access and obligations

| Source and section | Finding and applicability |
|---|---|
| [Cyber Verification Program, Access tiers, Availability and Data retention](https://support.claude.com/en/articles/14604842-cyber-verification-program) | The October 6, 2026 program update distinguishes Defense, Red Team and Specialized grants. Individuals are limited to Defense. Retention and platform exceptions require separate confirmation. The sources do not establish a one-to-one “Mythos Red” product mapping. |
| [CVP Security Requirements, sections 1–5](https://support.claude.com/en/articles/17202708-cyber-verification-program-security-requirements) | All grants carry obligations for attribution, security contact, investigation, reporting, cooperation and review. The 72-hour suspected misuse and 24-hour incident reporting provisions are Anthropic-specific. Defense users face strengthened authentication and credentials by 2027-02-28. Interim organization Defense keys have storage, single-assignee and seven-day rotation constraints. Red Team and Specialized already impose stronger MFA, short-lived platform credentials, managed devices and independent network controls. Specialized adds SSO and stronger endpoint safeguards. Do not transplant those deadlines into V06 or V11. |
| [Assign a program, Give a Console workspace access and Troubleshooting](https://support.claude.com/en/articles/16764810-assign-a-program-to-workspaces-in-claude-console) | Grant activation, approved membership and seat limits are separate checks. Recheck effective access after changes. |
| [Workspaces, Managing workspaces](https://platform.claude.com/docs/en/manage-claude/workspaces) | Teams can separate membership, limits and keys. An administrative workspace boundary cannot prove runtime isolation. |
| [Use Claude Security, Getting started, Access and sharing, Claude Security plugin for Claude Code](https://support.claude.com/en/articles/14661296-use-claude-security) | Hosted scans involve repository grants, separate finding visibility and no ZDR support. The plugin follows a different execution and model path. Compare H by auditing readers as well as repository permissions. Do not import these access or retention terms into Defense Factory. |

## Where work runs

| Source and section | Finding and applicability |
|---|---|
| [Agent SDK deployment, Threat model and Built-in security features](https://code.claude.com/docs/en/agent-sdk/secure-deployment) | Combine permission checks, workload isolation, network policy and credential separation when reading untrusted material. |
| [Choosing an environment, Compare the options and What a self-hosted sandbox doesn’t change](https://platform.claude.com/docs/en/managed-agents/choosing-an-environment) | Hosting tools locally leaves conversation and tool-result transfer. Choice of compute alone does not establish data locality. |
| [Managed Agents security, Limit the network, Keep credentials in vaults and Approve risky actions](https://platform.claude.com/docs/en/managed-agents/secure-deployment) | Configure outbound restrictions explicitly. Separate web tools and credential injection from sandbox routing. Verify existing sessions after a policy change. |
| [Self-hosted sandboxes, How it works and Session resources](https://platform.claude.com/docs/en/managed-agents/self-hosted-sandboxes) | A worker on customer infrastructure executes tools for a provider-managed session. Resource restrictions and key handling are specific to this product. |
| [Security model, What you own and What Anthropic cannot do for you](https://platform.claude.com/docs/en/managed-agents/self-hosted-sandboxes-security) | The operator owns the worker image, permissions, isolation, network and environment credentials. |
| [Self-hosted Managed Agents, What runs where and What leaves your network](https://platform.claude.com/docs/en/managed-agents/self-hosted) | Moving the server as well as workers transfers loop and storage duties. Inputs and tool results still travel to the inference provider. The worker alone does not isolate its shell. |
| [Permissions, Permission system](https://code.claude.com/docs/en/permissions) and [Bash sandboxing, Tools and programs that run outside the sandbox](https://code.claude.com/docs/en/sandboxing) | Tool rules, shell restrictions and whole-machine isolation have different coverage. An approved command does not authorize arbitrary downstream connections. |

## Private-beta containment series

| Source and section | Finding and applicability |
|---|---|
| [Getting started, Overview of best practices](https://support.claude.com/en/articles/17316076-agent-containment-best-practices-getting-started-private-beta) | Recommendations vary with supervision. Autonomous work needs stronger independent isolation and bounds. No reliance on classifier availability. |
| [Sandboxing, Properties to aim for, Model calls can reach the internet and Kata runtime caveat](https://support.claude.com/en/articles/17316105-agent-containment-best-practices-sandboxing-private-beta) | Isolate tools by hardware boundary, protect metadata, keep the loop outside, constrain API-side fetches and bound work. The example depends on KVM and Kata’s deprecated Go runtime for Firecracker. Do not copy that dependency by default. |
| [Auto mode, Requirements and Side effects](https://support.claude.com/en/articles/17316089-agent-containment-best-practices-auto-mode-private-beta) | The Claude Code classifier is model and organization dependent. Unavailable review refuses calls. It cannot enforce network isolation. It is separate from Codex Auto-review. |
| [Prompt injection, Limiting what an injection can achieve](https://support.claude.com/en/articles/17316099-agent-containment-best-practices-prompt-injection-private-beta) | Treat outputs as untrusted. Narrow destinations and privileges, and avoid carrying agent-written context into later attempts. |
| [Offline monitoring, Overview, proxy logs and transcript review](https://support.claude.com/en/articles/17316112-agent-containment-best-practices-offline-monitoring-of-agent-transcripts-private-beta) | Recommends at least 30 days of off-host transcripts and proxy logs, with pattern checks and review. L11 proposes a different content scope and 90-day local window. Redaction sacrifices some reconstruction detail. |
| [Online monitoring, How the classifier works and What the score means](https://support.claude.com/en/articles/17313886-agent-containment-best-practices-online-monitoring-private-beta) | The optional Messages API score prioritizes review of prior behavior. It is not a calibrated probability or a stop. Claude Code does not expose it. The lab does not depend on this feature. |

## Unresolved questions

No Claude entitlement is needed for this design. Reconfirm program names, platform coverage and beta availability before considering any future adoption.
