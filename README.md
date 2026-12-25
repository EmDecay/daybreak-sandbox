# Daybreak Sandbox

[**Documentation index**](docs/README.md) · [Quick start](#try-a-containment-check) · [Setup and credentials](docs/setup.md) · [Operator runbook](docs/runbook.md)

An open source reference architecture for security and platform teams
evaluating OpenAI Daybreak for authorized internal work. It combines
executable Python policy examples with OpenTofu designs for disposable AWS
environments.

**All three workflows ship disabled.** You can test authorization, emergency
stop and cleanup decisions locally without an AWS account, API key or
Daybreak grant. Live use requires your own [integrations](docs/architecture.md#implementation-boundaries)
and a separate [release decision](docs/evidence-and-release.md) for each workflow.

## Getting started

**Just exploring?** [Run the local example below](#try-a-containment-check).
You can skip organization setup and AWS entirely.

**Setting up the lab for your team?** Start with the
[documentation index](docs/README.md) or follow these guides in order.

| Step | Guides | What to do |
|---|---|---|
| 1. Choose a workflow | [Architecture](docs/architecture.md) · [Access and scope](docs/access-and-scope.md) | Identify where the work runs, which approvals you need and who can stop it. |
| 2. Configure your organization | [Setup and credentials](docs/setup.md) · [Adoption guide](docs/adoption.md) | Copy the templates outside the checkout, replace the placeholders and validate your profile. |
| 3. Prepare the environment | [Hosted scans](docs/hosted-scans.md) · [AWS bootstrap and recovery](docs/bootstrap-and-recovery.md) | Follow the hosted guide for repository scans. Use the AWS guide only for supervised or autonomous runs. |
| 4. Verify the controls | [Testing guide](docs/testing.md) · [Operator runbook](docs/runbook.md) | Run the synthetic checks, then review the authorized pilot, shutdown and cleanup procedures. |
| 5. Decide whether to go live | [Adopter checklist](docs/adopter-checklist.md) · [Evidence and release](docs/evidence-and-release.md) | Record evidence privately and approve each workflow separately. |

## Try a containment check

What happens if an analyst approves a change, security stops the run, and
the request arrives late?

From the repository root, use [uv](https://docs.astral.sh/uv/getting-started/installation/)
and Python 3.12 or later in a credential-free environment. The first run
may download dependencies.

```sh
uv run --no-cache --locked python -m unittest tests.containment.test_receiver.ReceiverTests.test_stop_wins -v
```

Expect one passing test and `OK`. The [test](tests/containment/test_receiver.py)
uses a temporary SQLite database. A second connection stops the run before
the [receiver](services/gateway/receiver.py) commits the change. The test
passes only if the receiver rejects the request and writes **zero markers**.

To check the AWS design too, follow the [full test guide](docs/testing.md#routine-checks).
The infrastructure tests use OpenTofu 1.13.x and run plans without applying them.

## Choose a workflow

| Workflow | Where work runs | What your organization supplies |
|---|---|---|
| [Hosted scanning (H)](docs/hosted-scans.md) | The provider’s cloud | Personal GitHub connection, repository consent, restricted findings access and a verified cancellation process. No AWS lab required. |
| [Supervised investigation (S)](docs/runbook.md#supervised) | Signed-in Codex on a disposable guest, supervised from a managed workstation | Approved workspace access, isolated login storage, a restricted session and independent shutdown. |
| [Autonomous run (A)](docs/runbook.md#autonomous) | A trusted orchestrator outside the disposable worker | Dedicated API project, brokered workload identity, a bounded grant for one attempt and a reachable responder. |

For supervised and autonomous work, every sensitive action requires a fresh
human decision. A run grant alone cannot authorize it.

The supervised workflow draws on [OpenAI’s reference architecture](https://cdn.openai.com/pdf/49112a33-7dc9-4fa7-89ea-095a57552ed2/supervised-investigations-with-daybreak-red-a-reference-architecture.pdf).
Your team supplies production images and live services. Use the
[coverage map](tests/coverage.csv) to identify which controls still need
evidence from your environment. Keep credentials, private configuration,
state and evidence out of Git.

## Feedback and contributions

- [Get help or share feedback](SUPPORT.md) about your experience with the lab.
- [Contribute a change](CONTRIBUTING.md) or [review the changelog](CHANGELOG.md).
- [Report a suspected vulnerability privately](SECURITY.md).

## License

[MIT](LICENSE)
