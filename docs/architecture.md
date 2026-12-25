# Trust boundaries

H runs entirely in the hosted environment. S keeps a person at the workstation
and the signed-in parent on a disposable guest. A keeps inference outside the
worker. S shares a guest between the parent and its commands, so it needs
stronger proof of process, socket and credential isolation. A shared AWS
account also makes account administrators a common trust dependency.

The diagram shows **intended connections after qualification**. Arrows
show requests, evidence delivery and control actions. An enrolled peer and a current lease are
required before a gateway can pass any work. Neither condition can be
established by a worker.

```text
PROVIDER BOUNDARY
 H initiator ── personal grant ──> hosted scan ──> authorized GitHub repo
 security ── freeze request ─────> provider controls
 reviewer <── restricted findings ── hosted scan

DISPOSABLE RUN                     TRUSTED CONTROL                 EXTERNAL
 S workstation ──> session endpoint ──> S parent
 S parent ───────────────────────> signed-in relay ─────────────> approved model
 S command ─┐
 A worker ──┴──> local gate ──> fixture
                 local gate ─────> action broker ───────────────> owned test tenant
 A worker ─── job poll ──────────> orchestrator ──> model broker ──> API project
 protected exporters ────────────> collector ──> redacted evidence
 security or watchdog ───────────> independent inventory lookup
 security or watchdog ───────────> emergency isolation and stop
```

The run network has no internet route. The [control](../infra/modules/control-network/resolver.tf)
and [run](../infra/modules/run-network/resolver.tf) DNS firewalls govern name
resolution. They cannot enforce a destination’s allowed operations. PrivateLink separates the logical
listeners. Network identity alone cannot distinguish two processes on S.
The [channel policy](../services/gateway/boundary.py) requires authenticated
origin and peer data. A remote operation needs further authority at the
[receiver](../services/gateway/receiver.py). Hosted exports never feed a
worker directly.

## State and consumer contracts

| Owner | Inputs and outputs | Consumer and lifetime | Plan checks |
|---|---|---|---|
| [Bootstrap](../infra/bootstrap/variables.tf) | [Backend settings and locations](../infra/bootstrap/outputs.tf) | Restricted state issuer, retained across deployments | [Bootstrap](../infra/bootstrap/tests/) |
| [Foundation](../infra/foundation/variables.tf) | [Composition](../infra/foundation/main.tf) and [publication boundary](../infra/foundation/outputs.tf) | Operator inventory stays private. Only the signed run contract goes to the provisioner. Durable. | [Root and modules](../infra/foundation/tests/) |
| [Identity](../infra/modules/identity/) | SAML metadata and signed groups determine role references | Foundation evidence and services | [Trust](../infra/foundation/tests/identity.tftest.hcl) |
| [Control network](../infra/modules/control-network/) | Zone and address choices determine subnets, endpoint access and audit destinations | Foundation tasks and run logging | [Routes](../infra/foundation/tests/control-network.tftest.hcl) |
| [Evidence](../infra/modules/evidence/) | Reader, writer and retention decision determine the protected bucket and key | Independent collector and reviewers | [Retention](../infra/foundation/tests/evidence.tftest.hcl) |
| [Control services](../infra/modules/control-services/) | Identities, service image digests, limits and subnets determine listeners and emergency authority | Control operators, endpoint consumers | [Separation](../infra/foundation/tests/services.tftest.hcl) |
| [Run](../infra/run/variables.tf) | Verified contract, scope and reserved address produce [inventory](../infra/run/main.tf) | Controller and independent responder, one state key per attempt | [Run](../infra/run/tests/run.tftest.hcl) |
| [Run network](../infra/modules/run-network/) | Mode and lease determine host bindings and endpoint inventory | Run compute, isolated until destroyed | [Paths](../infra/run/tests/run-network.tftest.hcl) |
| [Run compute](../infra/modules/run-compute/) | Approved guest images and ceilings determine instance and volume inventory | Independent reconciliation | [Hosts](../infra/run/tests/run-compute.tftest.hcl) |

## Implementation boundaries

The Python components exercise local decisions and transactions. SQLite
serializes the inert marker effect with revocation in one file. Copying this
code onto several hosts with separate databases would lose that guarantee.
The AWS tables are a design target. An adopter must implement authenticated
operator endpoints, a shared conditional transaction adapter, independent
inventory acknowledgment, deployment fencing, a signed contract publisher
and verifier, and a separate emergency isolation service. The digest input in
[run](../infra/run/variables.tf) needs a trusted verifier. Never derive the
expected value from an untrusted incoming object.

The OpenTofu design reserves NAT addresses without opening private egress,
defines zero-replica control services and leaves run ACLs closed. No trusted
image, issuer, external egress firewall, private service connector, alert subscription or
model traffic is supplied. The [guest templates](../images/agent/) are
restrictions for a future managed image. Adopters supply the image build,
runtime launchers, local supervisor, authenticated transports, evidence writer,
network enforcement, real API broker and verified shutdown. An image tag or
test identifier cannot prove enrollment. With metadata disabled, independently
bind the actual allocation, role, image and fresh public key to a one-use
challenge before removing setup access. The [binding checks](../services/control/enrollment.py)
consume the independent verifier’s result and prevent reusing its challenge.
The trusted issuer must require all host bindings before issuing the
host-enrollment receipt. Reject substitutions and replay.
Keep the image out of service without a supported proof.

## Extend without widening a peer

For a third analyst, verify quotas and spend, reserve a third disjoint /24,
and change the foundation limit and trusted allocator together under a
freeze. Keep existing assignments unchanged. Compare the two peer plans and
inventories before and after, run the [capacity check](../tests/qualification/test_safety.py),
then verify it independently in AWS. Drain excess attempts before lowering
the limit. Quarantine consumes capacity.

For a new organization-owned destination, require a private owner record for
the exact tenant, TLS identity, addresses, method, path, data, volume, expiry,
downstream policy, cancellation and retry window. Issue only the matching
broker identity and scope. Refuse redirects, mixed resolutions and arbitrary
relay. Verify a permitted read, a denied sibling, and revocation before a
queued effect. Keep mutations closed unless the receiver can serialize
approval consumption, revocation and the effect. Never add a general worker
route or let the model choose a URL.
