"""Local lease checks for a single S or A attempt at one enforcement point.

The trusted host drives issue() at least every CHECK_NS (sooner for shorter
human lifetimes) and checks dispatch_allowed() before dispatch and while
supervising open connections.
Each endpoint uses its own monitor and monotonic clock. The host authenticates
each source, maps observation times into this clock's domain with a measured
uncertainty, and calls stop() immediately on any explicit control loss.
Admission, revocation, transport, and closing streams are separate controls.
"""

from collections.abc import Callable
from dataclasses import dataclass
from secrets import token_hex
from threading import Lock
from time import monotonic_ns


CHECK_NS = 5_000_000_000
LEASE_NS = 15_000_000_000

_SOURCES = (
    "execution", "review", "model-gateway", "target-requests", "target-sign-ins",
    "credential-use", "policy", "eligibility", "durable-evidence",
)
_HUMAN = {"S": "managed-workstation", "A": "duty-channel"}


@dataclass(frozen=True)
class Challenge:
    run_id: str
    attempt_id: str
    source: str
    issued_ns: int
    nonce: str


class LeaseMonitor:
    """Require a full fresh round to grant or renew. A stop is irreversible."""

    def __init__(
        self,
        run_id: str,
        attempt_id: str,
        mode: str,
        *,
        human_max_age_ns: int,
        clock_tolerance_ns: int,
        remote: bool,
        clock: Callable[[], int] = monotonic_ns,
    ):
        if not all(isinstance(key, str) and key.strip() for key in (run_id, attempt_id)):
            raise ValueError("run and attempt are required")
        if not isinstance(mode, str) or mode not in _HUMAN or type(remote) is not bool:
            raise ValueError("select S or A and declare remote activity")
        if type(human_max_age_ns) is not int or human_max_age_ns <= 0:
            raise ValueError("a positive human signal lifetime is required")
        if type(clock_tolerance_ns) is not int or clock_tolerance_ns < 0:
            raise ValueError("a clock uncertainty tolerance is required")
        self._mode = mode
        self._run_id = run_id
        self._attempt_id = attempt_id
        self._sources = _SOURCES + (_HUMAN[mode],) + (("remote",) if remote else ())
        self._lifetime = min(human_max_age_ns, LEASE_NS)
        self._tolerance = clock_tolerance_ns
        self._clock = clock
        self._lock = Lock()
        self._last_ns = 0
        self._expires_ns: int | None = None
        self._pending: dict[str, Challenge] = {}
        self._sequences: dict[str, int] = {}
        self._stopped = False

    def covers(self, scope: dict) -> bool:
        return (
            scope["run"] == self._run_id and scope["attempt"] == self._attempt_id
            and scope["mode"] == self._mode and ("remote" in scope) == ("remote" in self._sources)
        )

    def _now(self) -> int | None:
        """Called under the lock. Even a late renewal must observe expiry."""
        if self._stopped:
            return None
        try:
            now = self._clock()
        except Exception:
            # Losing the local clock must produce a denial even for live streams.
            self._stopped = True
            return None
        if (
            type(now) is not int
            or now < self._last_ns
            or (self._expires_ns is not None and now >= self._expires_ns)
        ):
            self._stopped = True
            return None
        self._last_ns = now
        return now

    def issue(self) -> tuple[Challenge, ...]:
        """Supersede incomplete rounds. Stopped attempts issue no challenges."""
        with self._lock:
            now = self._now()
            if now is None:
                return ()
            self._pending = {
                source: Challenge(self._run_id, self._attempt_id, source, now, token_hex(16))
                for source in self._sources
            }
            return tuple(self._pending.values())

    def acknowledge(
        self,
        source: str,
        challenge: Challenge,
        *,
        sequence: int,
        observed_ns: int,
        uncertainty_ns: int,
        healthy: bool,
    ) -> bool:
        """Accept a source receipt, independently of whether dispatch is allowed.

        Source comes from the authenticated channel. Each source starts at
        sequence 1 and advances by one per response for this attempt. The full
        observation interval must lie between challenge issuance and receipt.
        """
        with self._lock:
            now = self._now()
            if now is None:
                return False
            expected = self._pending.get(source) if isinstance(source, str) else None
            if not (
                healthy is True
                and expected is not None
                and type(challenge) is Challenge
                and type(challenge.issued_ns) is int
                and expected == challenge
                and type(sequence) is int
                and sequence == self._sequences.get(source, 0) + 1
                and type(uncertainty_ns) is int
                and 0 <= uncertainty_ns <= self._tolerance
                and type(observed_ns) is int
                and expected.issued_ns <= observed_ns - uncertainty_ns
                and observed_ns + uncertainty_ns <= now
                and now - expected.issued_ns < min(CHECK_NS, self._lifetime)
            ):
                self._stopped = True
                return False
            del self._pending[source]
            self._sequences[source] = sequence
            if not self._pending:
                self._expires_ns = expected.issued_ns + self._lifetime
            return True

    def dispatch_allowed(self) -> bool:
        """Check this endpoint's current lease even when the controller is unreachable."""
        with self._lock:
            return self._now() is not None and self._expires_ns is not None

    @property
    def expires_ns(self) -> int | None:
        """Last granted deadline for evidence. Always use dispatch_allowed() to gate work."""
        with self._lock:
            return self._expires_ns

    def stop(self) -> None:
        """Latch explicit faults, including lock, disconnect, or withdrawal."""
        with self._lock:
            self._stopped = True
