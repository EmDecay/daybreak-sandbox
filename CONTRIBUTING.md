# Contributing to Daybreak Sandbox

Focused pull requests are welcome, including corrections to examples,
clearer setup instructions and tests for failure cases. For a small,
self-contained change, go straight to a pull request. For a change to who
can authorize work, what a worker can reach or how shutdown works, describe
the proposed behavior and trade-offs in an [issue](https://github.com/EmDecay/daybreak-sandbox/issues)
first so the design can be discussed.

**Suspected vulnerability?** Follow [SECURITY.md](SECURITY.md) before
posting code, tests or details publicly.

## Make a change

1. Fork the repository if needed and create a branch from `main`. Keep the
   change focused on one outcome. Use descriptive commits such as
   `docs: clarify the hosted grant check`.
2. Use a credential-free environment and synthetic fixtures. Python inherits
   your shell environment. Keep private profiles, keys, state, saved plans,
   customer data and live evidence out of the branch and PR.
3. For a behavior change, add a check that would catch the defect or
   regression. Preserve closed defaults and independent authorization for
   each workflow. Describe any change to the [trust boundaries](docs/architecture.md).
4. Update the [owning guide](docs/README.md) if setup, interfaces or behavior
   change. Update the [coverage map](tests/coverage.csv) if a control or its
   evidence changes. Add a short [changelog entry](CHANGELOG.md#unreleased)
   for changes adopters need to know about.

## Check your work

Start with the narrowest relevant check. For example, with Python 3.12+
and uv, run the policy suite from the repository root.

```sh
uv run --no-cache --locked python -m tests.routine --suite policy
```

For documentation changes, check links and run the affected local examples.
For shared behavior or infrastructure, check all affected workflows and
run the full routine suite with OpenTofu 1.13.x.

```sh
uv run --no-cache --locked python -m tests.routine
```

Follow the [testing guide](docs/testing.md) for prerequisites and suite
selection. Native tests must explicitly use `command = plan`. Review the
test, provider configuration and module source before changing the
[reviewed digests](tests/reviewed-plans.json). Register new suites in the
[runner](tests/routine.py). Never run an apply or a live qualification
against a real account to demonstrate a contribution.

## Open the pull request

Target `main`. Explain the problem, the change and how a reviewer can
verify it. Report failures, skipped checks and remaining uncertainty.
Identify any deployment-specific verification separately. A passing local
test cannot establish a live security guarantee.

Wait for [Offline validation](docs/testing.md#pull-request-checks) to pass.
Keep local journals and execution reports out of the PR. The tracked design
references under `plans/` support the public control map and qualification
checks. Preserve those links when revising the design.

Review the final diff for private information. Keep discussion about the
change, respond to review with evidence and explain significant trade-offs.
