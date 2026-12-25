"""Offline admission. Identity, configuration and receipts come from trusted owners.

Only the requested scope is analyst input. No caller-supplied flag is an
authentication mechanism. Keep this boundary behind the organization's IdP.
"""

import hashlib
import json
import re
from dataclasses import dataclass
from datetime import UTC, datetime
from pathlib import Path

from jsonschema import Draft202012Validator, FormatChecker

POLICIES = Path(__file__).resolve().parents[2] / "policies"
SCHEMA = json.loads((POLICIES / "run.schema.json").read_text())
VALIDATOR = Draft202012Validator(SCHEMA, format_checker=FormatChecker())
RULES = json.loads((POLICIES / "modes.json").read_text())
COORDINATOR = json.loads((POLICIES / "coordinator.json").read_text())
REF = re.compile(r"[a-zA-Z0-9][a-zA-Z0-9_.-]{0,127}")


class Denied(Exception):
    """Only constant reason codes and policy-owned check names may be exposed."""


def require(condition, reason):
    if not condition:
        raise Denied(reason)


def digest(value):
    encoded = json.dumps(value, sort_keys=True, separators=(",", ":"), allow_nan=False)
    return hashlib.sha256(encoded.encode()).hexdigest()


def utc(text):
    require(isinstance(text, str) and len(text) == 20, "invalid-utc")
    try:
        return datetime.strptime(text, "%Y-%m-%dT%H:%M:%SZ").replace(tzinfo=UTC)
    except (TypeError, ValueError, OverflowError):
        raise Denied("invalid-utc") from None


def reference(value):
    return isinstance(value, str) and REF.fullmatch(value) is not None


@dataclass(frozen=True)
class Actor:
    principal: str
    role: str

    def check(self, permission):
        require(reference(self.principal) and permission in RULES["roles"].get(self.role, []),
                "role-denied")


@dataclass(frozen=True)
class Eligibility:
    actor: Actor
    # Revision changes on direct, inherited, or project membership changes.
    revision: str
    modes: frozenset[str]
    grant: str
    scope_digest: str
    # Independently verified evidence keyed by check, bound to this exact scope.
    receipts: dict[str, tuple[str, str]]


def required_checks(scope):
    mode = scope["mode"]
    checks = set(RULES["common"] + RULES[mode]["required"])
    if mode != "H" or scope["scan"]["restricted"]:
        checks.update(RULES["red"])
    if mode != "H":
        checks.update(RULES["isolated"])
    if "remote" in scope:
        checks.update(RULES["remote"])
    if mode == "A" and scope["model"] == "gpt-6.2-cyber":
        checks.add("additional-model-approval")
    return checks


def check_profile(organization, mode, now):
    require(mode in ("H", "S", "A") and isinstance(organization, dict)
            and type(organization.get("version")) is int
            and organization.get("version") == RULES["version"]
            and reference(organization.get("organization")), "unverified-organization")
    profile = organization.get(mode)
    fields = {"H": {"workspace", "repository"}, "S": {"workspace", "model"},
              "A": {"project", "program", "model"}}[mode]
    require(isinstance(profile, dict) and set(profile) == fields | {"owner", "grant", "expires"}
            and all(reference(profile[key]) for key in fields | {"owner", "grant"}),
            "unverified-profile")
    require(now < utc(profile["expires"]), "expired-profile")
    if mode == "A":
        require(profile["project"].lower() != "default", "default-project")
        require(profile["model"] in RULES["A"]["programs"].get(profile["program"], []),
                "unsupported-program")
    return profile


class Policy:
    def __init__(self, organization, switches=None):
        self.organization = organization
        self.switches = switches if switches is not None else {
            m: RULES[m]["enabled"] for m in "HSA"
        }
        self.revision = digest([SCHEMA, RULES, COORDINATOR])

    def admit(self, scope, identity, now, *, provisioning=False):
        require(VALIDATOR.is_valid(scope) and scope["run"] != scope["attempt"]
                and all(type(n) is int for n in scope["limits"].values()), "invalid-scope")
        mode = scope["mode"]
        require(self.switches.get(mode) is True, "mode-closed")
        profile = check_profile(self.organization, mode, now)
        identity.actor.check("request")
        require(identity.actor.principal == scope["operator"] and mode in identity.modes
                and reference(identity.revision), "ineligible-operator")
        require(identity.grant == profile["grant"]
                and scope["organization"] == self.organization["organization"], "grant-mismatch")
        require(scope["policy"] == self.revision and identity.scope_digest == digest(scope),
                "scope-mismatch")
        start, end = utc(scope["start"]), utc(scope["expires"])
        require(start <= now < end <= utc(profile["expires"]), "outside-window")
        require((end - start).total_seconds() <= scope["limits"]["seconds"], "duration")
        for field in ("workspace", "model", "project", "program"):
            require(scope.get(field) == profile.get(field), "profile-mismatch")
        if mode == "H":
            require(scope["target"] == profile["repository"], "repository-mismatch")
        checks = required_checks(scope)
        if provisioning and mode in ("S", "A"):
            # These receipts can exist only after the denied resources exist.
            checks.difference_update({"host-enrollment", "preflight", "boundary-checks"})
        for check in sorted(checks):
            proof = identity.receipts.get(check)
            require(isinstance(proof, tuple) and len(proof) == 2
                    and reference(proof[0]) and now < utc(proof[1]), "missing:" + check)
        return identity.scope_digest
