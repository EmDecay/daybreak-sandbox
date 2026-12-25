# Test the reference architecture

Run commands from the repository root on a trusted, credential-free checkout.

- **Python checks and profile validation** require [uv](https://docs.astral.sh/uv/getting-started/installation/)
  and [Python 3.12 or later](../pyproject.toml). No OpenTofu installation or
  tenant login is needed for the first check.
- **Infrastructure checks and the full suite** also require [OpenTofu](https://opentofu.org/docs/intro/install/)
  matching the [root version constraint](../infra/bootstrap/versions.tf).
  Check with `tofu version`. Use a trusted writable `TF_PLUGIN_CACHE_DIR` for
  repeated runs.
- **AgentKit** is optional for adopters. In an AgentKit workspace prefix
  heavy commands with `ak host gate --`.

The checks use synthetic data. Dependency and provider downloads can still
contact public registries. Use the committed locks and keep installation
errors separate from policy denials.

## First check

```sh
uv run --no-cache --locked python -m unittest tests.policy.test_admission.Admission.test_missing_personal_grant -v
```

In an AgentKit workspace you can use the host gate for this check too.

```sh
ak host gate -- uv run --no-cache --locked python -m unittest tests.policy.test_admission.Admission.test_missing_personal_grant -v
```

Expect one passing case. Open the [test](../tests/policy/test_admission.py)
to see which receipt was removed. The hosted path must deny
`missing:personal-github`. Use the [grant lookup](access-and-scope.md#find-the-missing-grant)
to identify the initiator and repository administrator. Neither a shared
connection nor an API grant fixes this denial.

## Routine checks

```sh
uv run --no-cache --locked python -m tests.routine --suite policy
uv run --no-cache --locked python -m tests.routine --suite run-network
uv run --no-cache --locked python -m tests.routine
```

Use `--help` on the [runner](../tests/routine.py) for all selections. Omit
the selector for the complete offline suite. Success requires exit 0.
Inspect each suite’s output for the original failure. A rejected input only
counts when the specified validation rejects it. Never interpret a missing
provider, credential or failed initialization as a successful negative test.

Python tests inherit the invoking process’s environment. Start the entire
suite without AWS credentials, login caches or provider tokens. The runner
creates a separate environment for OpenTofu subprocesses, with a temporary
home and no inherited AWS credential variables. Native tests use isolated
copies, backend-free initialization, synthetic provider settings and explicitly
selected plans. Deny cloud access in CI. Review new data sources and providers for network reads before merging.
A plan command can still contact services if the configuration changes.
Never run routine tests against a live backend.

When changing a native case, review its complete diff, provider settings and
module source. Every run needs an explicit `command = plan`. Update only the
corresponding SHA-256 in the [reviewed list](../tests/reviewed-plans.json)
after review. For a new suite update the runner's expected set too. A missing,
extra, empty or unreviewed native suite stops execution before OpenTofu starts.
Rerun the affected module, its composing root and then the full suite.
Temporary working directories are disposable. Never delete an existing
backend, lock or evidence store to recover a test.

## Pull request checks

The [CI workflow](../.github/workflows/ci.yml) runs the complete routine
suite on branch pushes and pull requests. The test process starts with an
isolated home directory, no inherited provider credentials and no deployment
step. It still needs network access for public dependencies.

For a failed **Offline validation** check, inspect the first failing step in
the pull request’s Checks tab. Reproduce the affected suite locally, then
run the full suite. If installation failed, verify the pinned action revision,
archive checksum and lock file before diagnosing policy behavior. Update
checksums together with tool versions for the runner’s operating system and
architecture. Keep the job name in sync with the required GitHub check.

## Separate integration boundary

[Coverage](../tests/coverage.csv) distinguishes local evidence from outstanding
operator checks. A platform owner with separate written authorization may
integrate [qualify](../tests/live.py) into a private driver. No live adapter
ships here. Keep its test role separate from emergency and evidence roles.
The security adapter must independently authenticate a single-use permit,
verify the authorized scope and exact reviewed plan, compare the planned
state key with the attempt, check tags and arrange an external deadline,
billing cutoff and cleanup even if the driver is killed. Reject shared roots
and any change outside that inventory. The operator checks the actual account,
region and role and can execute only the authorized attempt.

Capture a complete baseline, observe effects independently, then fence,
revoke and clean up on every exit. Compare against the same baseline including
approved retained assets. On interruption, unknown results or a difference,
retain the reservation and assign a responder. Reconcile using
[recovery](bootstrap-and-recovery.md) before any fresh attempt. Cloud resources,
storage, model use and retained evidence can incur charges. H requires the
separate [provider procedure](hosted-scans.md).
