# Security policy

If a flaw in Daybreak Sandbox could expose data, bypass an approval or
defeat containment, **report it privately**. This includes unsafe defaults
and setup instructions as well as code and infrastructure definitions.

## Report a vulnerability

1. Sign in to GitHub and open the repository’s [Security tab](https://github.com/EmDecay/daybreak-sandbox/security).
2. Select **Report a vulnerability** and follow [GitHub’s private reporting process](https://docs.github.com/en/code-security/how-tos/report-and-fix-vulnerabilities/report-privately).
3. Include the affected commit or release, workflow, relevant files, expected
   protection, observed behavior and likely impact. A minimal example using
   synthetic data or a failing local test is ideal.

Keep the report, proposed fix and related discussion private until disclosure
is coordinated. Do not open a public issue or pull request with vulnerability
details. If the private form is unavailable, use [Issues](https://github.com/EmDecay/daybreak-sandbox/issues)
only to ask for a private contact, without describing the flaw.

Even in a private report, omit credentials, personal data, real findings,
private repository contents, raw logs, OpenTofu state and saved plans.
Do not test against another organization’s systems.

## If an installation is affected

Follow your organization’s incident process immediately. Use the
[hosted freeze procedure](docs/hosted-scans.md#verify-a-freeze) for hosted
scans or [stop and contain](docs/runbook.md#stop-and-contain) for supervised
and autonomous work. Revoke exposed credentials through their issuer and
preserve evidence in your approved private system.

The maintainers cannot stop your deployment or revoke your grants. Follow
any required [provider reporting steps](docs/access-and-scope.md#offboard-or-suspend-active-access)
separately. For a flaw confined to a third-party product, contact that
vendor through its security reporting channel.
