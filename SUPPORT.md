# Getting help

For questions, reproducible bugs and feedback about the reference architecture,
[search existing issues](https://github.com/EmDecay/daybreak-sandbox/issues)
before [opening a new issue](https://github.com/EmDecay/daybreak-sandbox/issues/new).
If the problem could weaken a security boundary, use the
[private reporting process](SECURITY.md) instead.

## Where to start

| Problem | First check |
|---|---|
| I want to try the lab without credentials. | [Run one local policy test](docs/testing.md#first-check). |
| My organization profile was rejected. | Find the reason in the [setup guide](docs/setup.md) and check the selected mode. |
| The profile passes, but I still cannot start. | Check the [grant owner](docs/access-and-scope.md#find-the-missing-grant) and [release criteria](docs/evidence-and-release.md#decide-independently). |
| A routine check fails. | Follow the [test guide](docs/testing.md#routine-checks) and identify the first failing command. |
| An active run may be unsafe. | Contact your responders and [stop the affected work](docs/runbook.md#stop-and-contain) immediately. |

## What to include in an issue

- The workflow and goal, the step where you got stuck and what you expected.
- For a bug, the commit or release, relevant tool versions and the smallest
  reproduction using invented data. Include a short, redacted error if useful.
- For feedback, what you tried, what was difficult and what would have helped.
  A proposed solution is optional.

Issues are public. Leave out tenant identifiers, credentials, private URLs,
screenshots of admin consoles, raw logs and state files. Direct access requests,
billing questions and account problems to your organization’s administrator
or provider. Repository maintainers cannot grant Daybreak or AWS access.

Have a fix ready? See [Contributing](CONTRIBUTING.md).
