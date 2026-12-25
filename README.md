# Daybreak Sandbox

An open source reference architecture for security and platform teams
evaluating OpenAI Daybreak for authorized internal work. It combines
executable Python policy examples with OpenTofu designs for disposable AWS
environments.

**All three workflows ship disabled.** You can test authorization, emergency
stop and cleanup decisions locally without an AWS account, API key or
Daybreak grant. Live use requires your own [integrations](docs/architecture.md#implementation-boundaries)
and a separate [release decision](docs/evidence-and-release.md) for each workflow.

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

## Adopt the design

1. **Review the [trust boundaries](docs/architecture.md).** The supervised
   workflow draws on [OpenAI’s reference architecture](https://cdn.openai.com/pdf/49112a33-7dc9-4fa7-89ea-095a57552ed2/supervised-investigations-with-daybreak-red-a-reference-architecture.pdf).
   This project supplies closed infrastructure definitions and local examples.
   Your team builds the production images and connects the live services.
2. **Follow the [setup guide](docs/setup.md).** Copy the templates outside
   the checkout, fill in the selected mode and validate its fields. Keep
   credentials, private configuration, state and evidence out of Git.
3. **Complete the [adopter checklist](docs/adopter-checklist.md) privately.**
   Use the [coverage map](tests/coverage.csv) to identify which controls
   still need evidence from your environment.

See the [documentation index](docs/README.md) for access, recovery,
incident response and testing procedures.

## Feedback and contributions

- [Get help or share feedback](SUPPORT.md) about your experience with the lab.
- [Contribute a change](CONTRIBUTING.md) or [review the changelog](CHANGELOG.md).
- [Report a suspected vulnerability privately](SECURITY.md).

## License

[MIT](LICENSE)
