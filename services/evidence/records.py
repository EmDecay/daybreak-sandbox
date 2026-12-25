"""Metadata-only evidence for an independently operated local sink."""

import json
import re
from datetime import UTC, datetime
from uuid import UUID

from services.control.policy import digest, require

EVENTS = {"admitted", "denied", "stopped", "quarantined", "closed", "released", "committed"}


def append(path, scope, event, event_id):
    # Never serialize the incoming object, error string, action arguments or identity.
    require(event in EVENTS and scope["mode"] in ("H", "S", "A")
            and re.fullmatch("[0-9a-f]{64}", scope["policy"]), "invalid-event")
    record = {
        "run": str(UUID(scope["run"])), "attempt": str(UUID(scope["attempt"])),
        "principal": digest(scope["operator"]), "mode": scope["mode"], "policy": scope["policy"],
        "event": event, "id": str(UUID(event_id)), "at": datetime.now(UTC).isoformat()
    }
    with path.open("a", encoding="utf-8") as stream:
        stream.write(json.dumps(record) + "\n")


def verify_purge(before, after, expired, held, *, complete):
    """Compare complete sets of (object key, version ID), including delete markers."""
    require(complete is True and before and expired and held
            and not expired & held and (expired | held) <= before, "incomplete-inventory")
    require(not expired & after and before - expired <= after, "unverified-purge")
