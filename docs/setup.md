# Where to put your organization’s settings

**To evaluate locally**, follow [the first test](testing.md#first-check).
Leave every placeholder unchanged. You need no account or keys.

**To prepare an installation**, start with the row for your mode. These steps
create private configuration inputs. They do not create resources or start a
scan. The final column identifies work that configuration alone cannot do.

| Mode | Fill in | Authentication | Who connects the remaining pieces |
|---|---|---|---|
| H · Hosted | Organization and H only | The initiator connects GitHub personally in the approved workspace. | The repository and workspace owners verify [cloud access, freeze and delivery](hosted-scans.md). Skip AWS setup. |
| S · Supervised | Organization, S and the AWS inputs | The analyst signs in to Codex through the approved workspace. | The endpoint team provides [managed images, transport and session termination](runbook.md#supervised). |
| A · Autonomous | Organization, A and the AWS inputs | A dedicated project trusts the broker’s workload identity. | The API and platform teams provide [federation, inference and responder controls](runbook.md#autonomous). |

## 1. Make a private working copy

Use a POSIX shell at the checkout root with the [Python prerequisites](testing.md).
Set `PRIVATE_PARENT` to the **absolute path** of an existing, access-controlled,
encrypted directory outside the checkout. For example, replace the path in
`PRIVATE_PARENT='/absolute/path/to/approved/private/storage'` before running
it. The directory must be writable. Each run below creates a new subdirectory.

```sh
LAB_DIR=$(
  set -eu
  umask 077
  parent=$(cd "${PRIVATE_PARENT:?Set PRIVATE_PARENT first}" && pwd -P)
  case "$parent/" in
    ("$(pwd -P)/"*) echo "Choose storage outside this checkout." >&2; exit 1 ;;
  esac
  dir=$(mktemp -d "$parent/daybreak.XXXXXXXX")
  cp policies/organization.example.json "$dir/organization.json"
  sed -E 's/\[([^]]+)\]\([^)]+\)/\1/g' docs/adopter-checklist.md > "$dir/checklist.md"
  printf '%s\n' "$dir"
)
printf 'Private working directory: %s\n' "${LAB_DIR:?Private copy failed}"
```

Stop if creation fails. Keep this shell open or set `LAB_DIR` to the printed
absolute path in a new shell. Use `checklist.md` privately for decisions and
evidence references. The copy keeps the labels and removes checkout-relative
links. Use the [linked checklist](adopter-checklist.md) for the procedures.

## 2. Edit organization.json

Use the [template](../policies/organization.example.json) and the
[grant acquisition procedure](access-and-scope.md#obtain-and-verify-organizational-access).
Keep `version` unchanged. Leave unselected sections as shipped. Use the
[identifier format](adoption.md#replace-the-example-grants) for references.
Never add credential fields. The checker validates only the selected section
and the shared organization fields.

| Field in the private copy | What goes here | Source |
|---|---|---|
| `organization` | Stable internal reference for the organization | IAM’s mapping of directory, workspace and API organization |
| Each selected section’s `grant` | Reference to that mode’s approval record, for example `approval-452` | Restricted approval register. This is never a token. |
| `owner`, `expires` | Accountable owner reference and earliest review deadline in `YYYY-MM-DDTHH:MM:SSZ` | Grant owner and scope decision |
| `H.workspace`, `H.repository` | Workspace and authorized private repository IDs | Workspace owner and GitHub installation inventory. Use an opaque ID for names containing a slash. |
| `S.workspace`, `S.model` | Approved workspace ID and signed-in model | Effective user access checked by the workspace owner |
| `A.project`, `A.model`, `A.program` | Dedicated project ID and exact model/program pair | API owner verifies the [provider table](https://developers.openai.com/api/docs/guides/daybreak) against [local policy](../policies/modes.json). |

For example, to check H, run the following command after editing. Substitute
`S` or `A` for each other mode under review.

```sh
uv run --no-cache --locked python -m services.control.profile H "${LAB_DIR:?Set LAB_DIR first}/organization.json"
```

The [profile checker](../services/control/profile.py) returns exit 1 on a
validation failure. Use the printed reason to locate the owner.

| Result | Next step |
|---|---|
| Cannot read profile JSON | Check the private path, file permissions and JSON syntax without printing the file. |
| `unverified-organization` or `unverified-profile` | Compare the organization reference, version and selected section’s exact keys and values with the template. Resolve any placeholders. |
| `invalid-utc` or `expired-profile` | Confirm the UTC format and obtain a current decision from the grant owner. Never extend an approval yourself. |
| `default-project` or `unsupported-program` | Ask the API owner to reconcile the dedicated project and permitted model/program pair. |
| Profile fields valid (exit 0) | Proceed to independent grant verification. The mode remains closed. |

Your control service must load this file and pass the parsed object to [Policy](../services/control/policy.py).
Follow [the authority integration](adoption.md#connect-the-authority) for
verified receipts and independent release decisions.

**H-only teams can stop configuring files here.** Complete the
[hosted procedure](hosted-scans.md) and the applicable private checklist items.

## 3. Prepare private AWS inputs for S or A

In the same shell, copy the two installation templates once. Keep a fresh
file per root. Never use the synthetic accounts or images from test fixtures.

```sh
(
  set -euC
  umask 077
  for root in bootstrap foundation; do
    cat "docs/examples/$root.tfvars.json.example" > "${LAB_DIR:?Set LAB_DIR first}/$root.tfvars.json"
  done
)
```

If either file already exists, the command stops without overwriting it.
Edit the existing inputs or create a fresh private directory.

Replace every angle-bracket placeholder and every `null`. Keep numerics as JSON
numbers. The examples are outside the OpenTofu roots to prevent automatic
loading. When separately authorized to plan, supply only the matching private
file with [OpenTofu’s variable-file option](https://opentofu.org/docs/language/values/variables/),
for example `-var-file="$LAB_DIR/foundation.tfvars.json"` from the foundation
root. That option does not configure the backend. First follow the
[deployment order and state migration procedure](bootstrap-and-recovery.md#deployment-order).

| Private file and fields | Owner and required input | Check before use |
|---|---|---|
| [Bootstrap](examples/bootstrap.tfvars.json.example) and [foundation](examples/foundation.tfvars.json.example) · `account_id`, `region` | Platform supplies the same dedicated 12-digit account and approved commercial region to both. | Compare the authenticated caller and region with the approved account. Stop on any mismatch. |
| Bootstrap · `initial_principal_arn`, `backend_namespace` | IAM supplies the same-account state session issuer role ARN. Platform picks the stable state prefix. | Check the role’s account, tag authority and [state trust policy](../infra/bootstrap/access.tf). |
| Foundation · `namespace`, `zones`, `control_cidr`, `run_pool_cidr` | Platform supplies a lab prefix, two distinct zones in-region and two aligned, non-overlapping private IPv4 ranges, each /16 through /22. | Exclude existing networks. Reserve one /24 per concurrent or quarantined attempt. |
| `federation.metadata`, `federation.groups` | IAM provides the **public SAML metadata XML content** as a JSON string, plus five distinct signed group values. | Compare [trust conditions](../infra/modules/identity/main.tf) with the directory’s regional audience, persistent subject, source identity, Group and ManagedDevice claims. A filename alone will fail. |
| `limits`, `retention_days` | Operations and privacy approve positive whole numbers for capacity, lease seconds, run seconds and evidence days. | Review the example two slots and 15-second lease. Lease must not exceed 15 seconds or run duration. Approve the proposed 90-day evidence policy separately. |
| `image_digests` | Build team supplies each reviewed control-service image digest with the `sha256:` prefix. | Verify against the approved image manifest and [ECR naming](../infra/modules/control-services/tasks.tf). No image binaries ship here. |
| `images`, `trust_roots` | Build and security teams supply three distinct regional [single-root EBS AMI IDs](../infra/modules/run-compute/main.tf), approved image digests and public trust-root fingerprints. | Use 64 lowercase hexadecimal characters **without** the prefix. Verify provenance independently. Never paste a signing key. |

To avoid escaping multiline XML by hand, an IAM operator with `jq` can set
`IDP_XML` to the approved public metadata file and run the following on a
fresh copy. Review the **new** file before selecting it as the foundation
variable file. Keep the original. If the command fails, treat the output
as incomplete and start with a fresh private copy.

```sh
(
  set -euC
  umask 077
  jq --rawfile xml "${IDP_XML:?Select public metadata}" '.federation.metadata = $xml' \
    "${LAB_DIR:?Set LAB_DIR first}/foundation.tfvars.json" > "$LAB_DIR/foundation-with-idp.tfvars.json"
)
```

## 4. Keep credentials at their point of use

There is **no shared API-key file**. The profile checker and routine tests
never need a provider token. Do not put secrets in JSON, variable files,
backend settings, machine images, plans, logs, prompts or the checkout.

| Credential or reference | Where it belongs | What to verify |
|---|---|---|
| H · GitHub authorization | Personal connection in the hosted provider’s UI | Only the selected private repository is accessible. |
| S · Signed-in Codex session | Protected, per-attempt login store managed by the endpoint team | Child commands cannot read or inherit it. Never copy a workstation login cache. |
| S · SSH host identity | Guest enrollment supplies the protected host key, public user CA and authorized attempt principals at the [template paths](../images/agent/sshd_config). The signing key stays with the issuer. | The template denies all sessions. Your team must supply and qualify the fixed launcher and both ends of shutdown. |
| S/A · AWS administrator and deployment credentials | Your organization’s approved federated session, scoped separately for bootstrap, backend and deployment | Verify caller identity and role before each operation. Supply role ARNs and public metadata only in configuration. |
| A · OpenAI inference | The broker operator configures the project’s workload identity provider, service account, AWS issuer, subject and audience. The broker obtains short-lived tokens at runtime. | Follow [AWS federation for OpenAI](https://developers.openai.com/api/docs/guides/workload-identity-federation/aws). Register every approved egress IP from the restricted operator inventory. The [example broker](../services/runner/broker.py) does not exchange tokens or send requests. |
| S/A · Signing and service credentials | Organization-managed signer, key service or credential broker | Publish verified public references only. Bind each operation to the right principal, service, purpose and expiry. Deny worker access. |

## 5. Generate each run from verified inputs

[Run input example](examples/run.tfvars.json.example) is a handoff specification
for the trusted provisioner. **Do not hand-fill a live reservation.** Generate
a new private file per attempt from these sources.

- From the [approved scope](../policies/run.schema.json), map `run` to `run_id`,
  `attempt` to `attempt_id`, `operator` to `owner_ref`, `policy` to `policy_digest`
  and `image` to `worker_image_digest`. Carry the approved `mode` and UTC
  `expires`. Resolve `target_profile` from the authorized target inventory.
- From the signed [foundation output](../infra/foundation/outputs.tf), pass
  the verified `run_contract` object as `foundation`. The independent verifier
  supplies `verified_foundation_sha256` using the [run root’s exact
  encoding](../infra/run/variables.tf), `sha256(jsonencode(var.foundation))`.
  Hashing a pretty-printed export can produce a different digest. Require
  independent signature verification before accepting the value.
  Confirm the approved `account_id` and `region` match.
- From the allocator and budget owner, supply `zone`, reserved `leased_cidr`,
  `compute.instance_type` and `compute.root_gib`. Bind the same IDs to the
  [backend location and session tags](../infra/bootstrap/outputs.tf).
  Never reuse an earlier attempt’s state.

Before live use, review the [remaining engineering work](architecture.md#implementation-boundaries)
and assign each item in the [organization checklist](adopter-checklist.md).
Only your release authority can approve a mode after verification.
