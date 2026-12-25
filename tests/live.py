"""Explicit integration entry point for an organization's trusted test driver.

This module is outside test discovery. It contains no provider credentials or
automatic deployment. The independent security adapter owns cleanup and audit.
"""

from dataclasses import dataclass
from datetime import UTC, datetime
from pathlib import Path
from typing import Protocol
from uuid import UUID
import hashlib
import re

from services.control.policy import reference, require


@dataclass(frozen=True)
class Permit:
    account: str
    region: str
    role: str
    mode: str
    run: UUID
    attempt: UUID
    approval: str
    plan_sha256: str
    deadline: datetime
    cost_micros: int

    @property
    def state_key(self):
        return f"runs/{self.run}/{self.attempt}/terraform.tfstate"


class Operator(Protocol):
    def caller(self) -> tuple[str, str, str]:
        """Return the effective account, region and dedicated test role."""

    def exercise(self, permit: Permit, reviewed_plan: bytes) -> str:
        """Enforce budget, ownership tags and deadline externally. Return a receipt."""


class Security(Protocol):
    def authorize(self, permit: Permit) -> bool:
        """Verify owner approval, unused attempt, clock, caps and independent stop."""

    def inventory(self, permit: Permit) -> frozenset[str]:
        """Require a complete inventory including retained assets and side effects."""

    def reconcile(self, permit: Permit, receipt: str) -> bool:
        """Correlate independent observations against every expected outcome."""

    def cleanup(self, permit: Permit) -> None:
        """Fence and clean only this attempt, preserving the baseline."""

    def quarantine(self, permit: Permit) -> None:
        """Keep reservations and assign incident ownership until reconciled."""


def qualify(permit: Permit, plan: Path, operator: Operator, security: Security):
    """Exercise only a disposable S/A root with a previously reviewable baseline."""
    require(permit.mode in ("S", "A") and isinstance(permit.run, UUID)
            and isinstance(permit.attempt, UUID) and permit.attempt != permit.run
            and re.fullmatch("[0-9]{12}", permit.account)
            and re.fullmatch("[a-z]{2}-[a-z]+-[1-9][0-9]*", permit.region)
            and reference(permit.approval) and reference(permit.role)
            and type(permit.cost_micros) is int and permit.cost_micros > 0, "invalid-permit")
    reviewed = plan.read_bytes()
    require(hashlib.sha256(reviewed).hexdigest() == permit.plan_sha256, "plan-changed")
    require(operator.caller() == (permit.account, permit.region, permit.role), "caller-mismatch")
    require(permit.deadline > datetime.now(UTC) and security.authorize(permit) is True, "not-authorized")
    try:
        baseline = security.inventory(permit)
        require(isinstance(baseline, frozenset), "missing-baseline")
    except BaseException:
        security.quarantine(permit)
        raise
    passed = False
    clean = False
    try:
        require(permit.deadline > datetime.now(UTC), "expired")
        receipt = operator.exercise(permit, reviewed)
        require(reference(receipt) and datetime.now(UTC) < permit.deadline
                and security.reconcile(permit, receipt) is True, "unverified")
        passed = True
    finally:
        try:
            security.cleanup(permit)
            after = security.inventory(permit)
            clean = isinstance(after, frozenset) and after == baseline
        finally:
            if not (passed and clean):
                security.quarantine(permit)
    require(clean, "cleanup-unverified")
    return receipt
