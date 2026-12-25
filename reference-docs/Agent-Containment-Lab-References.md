# Agent containment lab references

**OpenAI Daybreak and Anthropic Cyber Verification Program (CVP)**  
Official sources checked December 24, 2026.

Use this index to derive requirements for an isolated cybersecurity lab. Start with the access rules for the intended tier, then choose the architecture that matches how the agent will run. The pairings below address similar design questions. Vendor tiers, product capabilities, and approval mechanisms differ.

## Start with these four sources

| Decision | OpenAI | Anthropic |
| --- | --- | --- |
| Which controls does our access tier require? | [Daybreak Trusted Access requirements](https://help.openai.com/en/articles/20001734-openai-daybreak-trusted-access-requirements) covers Blue and Red eligibility, authentication, API access, and conditions for zero data retention. | [CVP Security Requirements](https://support.claude.com/en/articles/17202708-cyber-verification-program-security-requirements) sets common obligations and additional controls for each access level. |
| What should the lab isolate and monitor? | [Recommended configuration for cybersecurity work](https://learn.chatgpt.com/docs/cyber-safety/recommended-configuration) covers higher-risk workflows, including autonomous testing. See the sections on independent monitoring, stopping when a control fails, and cleanup. | [Agent containment best practices — Sandboxing](https://support.claude.com/en/articles/17316105-agent-containment-best-practices-sandboxing-private-beta) covers the microVM design, agent loop placement, outbound traffic initiated by the model API, run limits, and supervision. |

**Planning dates to recheck before building.** The OpenAI requirements above identify January 30, 2027 for Daybreak Red API workload identity federation or IP allowlisting. Anthropic identifies February 28, 2027 for updated Defense Access authentication and credential requirements. Check the applicable tier, platform, and effective date before selecting an identity design.

## Reference designs and program access

| Lab decision | OpenAI | Anthropic |
| --- | --- | --- |
| Establish the execution model | [Deploying Daybreak Red](https://openai.com/business/learn/deploying-daybreak-red/) and the [reference architecture PDF](https://cdn.openai.com/pdf/49112a33-7dc9-4fa7-89ea-095a57552ed2/supervised-investigations-with-daybreak-red-a-reference-architecture.pdf). For supervised investigations, see pp. 3–5 for components and controls and pp. 6–9 for setup and oversight. | [Agent containment — Getting started](https://support.claude.com/en/articles/17316076-agent-containment-best-practices-getting-started-private-beta) distinguishes interactive and autonomous runs. The sandboxing guide above gives the detailed design and flags a runtime deprecation in its example. |
| Understand program scope | [Expanding Daybreak as the Cyber Defense Window Narrows](https://openai.com/index/expanding-daybreak-as-the-cyber-defense-window-narrows/) gives background on Blue, Red, and safeguards. Use the current requirements above for access decisions. | [Cyber Verification Program](https://support.claude.com/en/articles/14604842-cyber-verification-program) explains tiers, platform availability, retention, and activation. |
| Separate lab access from ordinary work | [Set up access for your team](https://help.openai.com/en/articles/20001531-openai-daybreak-set-up-access-for-your-team) and [Daybreak migration and organization consolidation](https://help.openai.com/en/articles/20001532-openai-daybreak-migration-org-consolidation-guide) cover user and API project access. | [Assign a program to workspaces](https://support.claude.com/en/articles/16764810-assign-a-program-to-workspaces-in-claude-console) and [Workspaces](https://platform.claude.com/docs/en/manage-claude/workspaces) cover program activation, membership, roles, and keys. |
| Assess hosted repository scanning separately | [Set up Daybreak Defense Factory](https://learn.chatgpt.com/docs/security/setup) describes repository connections and scan options. | [Use Claude Security](https://support.claude.com/en/articles/14661296-use-claude-security) describes repository permissions, data handling, and differences between hosted and plugin scans. |

## Execution, identity, and network boundaries

| Lab decision | OpenAI | Anthropic |
| --- | --- | --- |
| Place the agent loop and tool execution | [Sandbox Agents](https://developers.openai.com/api/docs/guides/agents/sandboxes) describes how an application running the Agents SDK can separate orchestration from code execution. | [Securely deploying AI agents](https://code.claude.com/docs/en/agent-sdk/secure-deployment) covers Agent SDK isolation. [Choosing an agent environment](https://platform.claude.com/docs/en/managed-agents/choosing-an-environment) compares managed deployment options. |
| Control credentials and outbound connections | [Sandbox security](https://developers.openai.com/api/docs/guides/agents-api/environments/security) distinguishes local and remote Model Context Protocol (MCP) connections and covers credential brokering. | [Secure your Managed Agents deployment](https://platform.claude.com/docs/en/managed-agents/secure-deployment) covers vaults, network limits, web tools, and permissions. |
| Define what the lab operator hosts | [Self-hosted sandboxes](https://developers.openai.com/api/docs/guides/agents-api/environments/self-hosted) places the executor on customer infrastructure while OpenAI runs the agent loop. | [Self-hosted sandboxes](https://platform.claude.com/docs/en/managed-agents/self-hosted-sandboxes) and the [security model](https://platform.claude.com/docs/en/managed-agents/self-hosted-sandboxes-security) describe operator duties. [Self-hosted Managed Agents](https://platform.claude.com/docs/en/managed-agents/self-hosted) also moves orchestration to the customer. Model calls still go to an inference provider. |
| Limit local command and file access | [Codex permissions](https://learn.chatgpt.com/docs/permissions) covers filesystem and network profiles. | [Claude Code permissions](https://code.claude.com/docs/en/permissions) and [Bash sandboxing](https://code.claude.com/docs/en/sandboxing) distinguish tool permissions from shell isolation. |

## Supervision, monitoring, and evidence

Anthropic labels its **Agent containment best practices** series private beta. Confirm feature availability on the selected model and platform before relying on a particular control.

| Lab decision | OpenAI | Anthropic |
| --- | --- | --- |
| Decide when a person must approve an action | [Codex Auto-review](https://learn.chatgpt.com/docs/sandboxing/auto-review) describes eligible actions. [Guardrails and human review](https://developers.openai.com/api/docs/guides/agents/guardrails-approvals) covers custom SDK workflows. | [Agent containment — Auto mode](https://support.claude.com/en/articles/17316089-agent-containment-best-practices-auto-mode-private-beta) describes the Claude Code classifier and its limits. |
| Handle untrusted instructions in retrieved content | [Designing AI agents to resist prompt injection](https://openai.com/index/designing-agents-to-resist-prompt-injection/) explains the threat and layered defenses. | [Agent containment — Prompt injection](https://support.claude.com/en/articles/17316099-agent-containment-best-practices-prompt-injection-private-beta) focuses on content an agent reads during an engagement. |
| Preserve evidence outside the agent’s control | [Codex security cookbook](https://learn.chatgpt.com/docs/enterprise/security-cookbook), especially “Monitor Codex activity,” covers telemetry, independent logs, and coverage gaps. | [Offline monitoring of agent transcripts](https://support.claude.com/en/articles/17316112-agent-containment-best-practices-offline-monitoring-of-agent-transcripts-private-beta) covers transcripts, proxy logs, review, and retention. |
| Determine what a live alert can stop | [Misalignment monitoring](https://developers.openai.com/api/docs/guides/safety-checks/misalignment-monitoring) distinguishes alerts from automatic stops by API and request context. | [Online monitoring](https://support.claude.com/en/articles/17313886-agent-containment-best-practices-online-monitoring-private-beta) describes an optional Messages API score for prioritizing review. The application decides how to respond. |
