"""Offline construction of bounded synthetic requests. No credentials or transport."""

from services.control.ledger import PAUSED
from services.control.policy import Denied, reference, require


def reserve(ledger, monitor, scope, identity, request, *, tokens, volume, cost_micros):
    """Trusted broker supplies upper bounds. Charge the full reservation even on failure."""
    require(scope["mode"] == "A" and scope["data"] == ["synthetic"], "unsupported-input")
    require(reference(request) and all(type(n) is int and n > 0 for n in (tokens, volume, cost_micros)),
            "missing-ceiling")
    with ledger.transaction() as sql:
        run = ledger._current(scope, identity, "active")
        require(monitor.covers(scope) and monitor.dispatch_allowed(), "no-lease")
        if ledger._charge(run, scope["limits"], request, tokens=tokens, volume=volume,
                         cost=cost_micros, inference=True, pending=True):
            return {
                "model": scope["model"], "access_programs": {"cyber": scope["program"]},
                "store": False, "tools": [], "parallel_tool_calls": False,
                "max_output_tokens": tokens, "input": "Reply with the word healthy.",
            }
    raise Denied("budget-exhausted")


def finish(ledger, monitor, scope, identity, request, status):
    """Settle a correlated terminal event. Return whether its result may be used."""
    with ledger.transaction() as sql:
        attempt = scope["attempt"]
        matched = sql("UPDATE reservations SET pending=0 WHERE request=? AND attempt=? AND pending=1 AND turn=1",
                      (request, attempt)).rowcount
        if status != "completed":
            ledger._fence(attempt)
            return False
        if not matched:
            return False
        try:
            run = ledger._current(scope, identity, "active", *PAUSED)
            require(monitor.covers(scope) and monitor.dispatch_allowed(), "no-lease")
            ledger._check_decision_deadline(run)
        except Denied:
            ledger._fence(attempt)
            return False
        return run["state"] == "active"
