"""One-use binding checks after verification by an independent attestation service.

The verifier must authenticate the host and challenge response without instance
metadata. Neither inventory tags nor a self-reported allocation are evidence.
"""

import re
from dataclasses import dataclass
from secrets import token_hex

from .policy import reference, require, utc


@dataclass(frozen=True)
class Host:
    attempt: str
    instance: str
    role: str
    image: str
    public_key_digest: str


def challenge(ledger, scope, identity, expected: Host, deadline):
    """Pin a fresh challenge to the control-plane allocation and observed public key."""
    with ledger.transaction() as sql:
        run = ledger._current(scope, identity, "reserved", provisioning=True)
        require(run["mode"] in ("S", "A") and expected.attempt == run["attempt"]
                and expected.role in ("worker", "target", "gateway")
                and re.fullmatch("i-[a-f0-9]{17}", expected.instance)
                and re.fullmatch("[a-f0-9]{64}", expected.image)
                and re.fullmatch("[a-f0-9]{64}", expected.public_key_digest)
                and (expected.role != "worker" or expected.image == scope["image"]), "invalid-host")
        require(ledger.clock() < utc(deadline) <= utc(scope["expires"]), "invalid-deadline")
        nonce = token_hex(32)
        require(sql("INSERT OR IGNORE INTO enrollment VALUES (?,?,?,?,?,?,?,NULL)",
                    (expected.attempt, expected.instance, expected.role, expected.image,
                     expected.public_key_digest, deadline, nonce)).rowcount, "duplicate-host")
        return nonce


def accept(ledger, scope, identity, verified: Host, nonce, *, receipt, metadata_disabled):
    """Consume an authenticated attestation, never a request from the guest."""
    with ledger.transaction() as sql:
        run = ledger._current(scope, identity, "reserved", provisioning=True)
        require(metadata_disabled is True and reference(receipt)
                and verified.attempt == run["attempt"], "invalid-attestation")
        row = sql("""SELECT deadline FROM enrollment WHERE attempt=? AND instance=? AND role=?
                    AND image=? AND key_digest=? AND challenge=? AND receipt IS NULL""",
                  (verified.attempt, verified.instance, verified.role, verified.image,
                   verified.public_key_digest, nonce)).fetchone()
        require(row and ledger.clock() < utc(row["deadline"]), "stale-or-mismatched-host")
        require(sql("UPDATE OR IGNORE enrollment SET receipt=? WHERE challenge=?",
                    (receipt, nonce)).rowcount, "duplicate-receipt")
        return verified
