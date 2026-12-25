"""The only supported effects are into the isolated marker table."""

import json
import re
from dataclasses import asdict, dataclass

from services.control.policy import Denied, digest, reference, require, utc


@dataclass(frozen=True)
class Action:
    operation: str
    target: str
    tool: str
    method: str
    marker: str = ""

    def classify(self, scope):
        require(scope["mode"] in ("S", "A") and reference(self.operation)
                and self.target in {scope["target"], scope.get("remote")} and reference(self.target)
                and self.method in scope["actions"] and self.tool in scope["tools"]
                and self.tool == "fixture", "outside-scope")
        if self.method == "health" and self.marker == "":
            return "read"
        require(self.method == "set-marker" and reference(self.marker), "unsupported-action")
        return "sensitive"


class Receiver:
    def __init__(self, ledger, monitor):
        self.ledger, self.monitor = ledger, monitor

    def _check(self, scope, identity, *states):
        run = self.ledger._current(scope, identity, *states)
        require(self.monitor.covers(scope) and self.monitor.dispatch_allowed(), "no-lease")
        return run

    def request(self, scope, identity, action, deadline=None):
        with self.ledger.transaction() as sql:
            run = self._check(scope, identity, "active")
            sensitive = action.classify(scope) == "sensitive"
            if sensitive:
                require(self.ledger.clock() < utc(deadline) <= utc(scope["expires"]), "deadline")
            volume = len(json.dumps(asdict(action)).encode()) + len("healthy")
            if self.ledger._charge(run, scope["limits"], action.operation, volume=volume, pending=sensitive):
                if not sensitive:
                    return "healthy"
                sql("UPDATE runs SET state='waiting', pending=?, deadline=? WHERE attempt=?",
                    (digest(asdict(action)), deadline, run["attempt"]))
                return "waiting"
        raise Denied("budget-exhausted")

    def approve(self, scope, identity, action, human, approval):
        """Only called on an authenticated human decision outside the worker."""
        with self.ledger.decision_transaction(scope["attempt"]) as sql:
            run = self._check(scope, identity, "waiting")
            human.check("decide-own-action")
            require(human == identity.actor and reference(approval), "wrong-approver")
            binding = digest(asdict(action))
            require(run["pending"] == binding, "changed-action")
            self.ledger._check_decision_deadline(run)
            require(sql("""INSERT OR IGNORE INTO operations
                         (id,attempt,binding,approval,epoch,generation,expires)
                         VALUES (?,?,?,?,?,?,?)""",
                        (action.operation, run["attempt"], binding, approval, run["epoch"],
                         run["generation"], run["deadline"])).rowcount, "replay")
            sql("UPDATE runs SET state='approved' WHERE attempt=?", (run["attempt"],))

    def commit(self, scope, identity, action, approval):
        with self.ledger.decision_transaction(scope["attempt"]) as sql:
            run = self._check(scope, identity, "approved", "active")
            require(action.classify(scope) == "sensitive", "not-mutation")
            binding = digest(asdict(action))
            operation = sql("""SELECT * FROM operations WHERE id=? AND attempt=? AND
                             binding=? AND approval=? AND epoch=? AND generation=?""",
                            (action.operation, run["attempt"], binding,
                             approval, run["epoch"], run["generation"])).fetchone()
            require(run["state"] == "approved" and run["pending"] == binding
                    and operation and not operation["committed"], "no-approval")
            if self.ledger.clock() < utc(operation["expires"]):
                sql("UPDATE operations SET committed=1 WHERE id=? AND attempt=?",
                    (action.operation, run["attempt"]))
                sql("UPDATE reservations SET pending=0 WHERE attempt=? AND request=? AND turn=0",
                    (run["attempt"], action.operation))
                sql("INSERT INTO markers VALUES (?,?,?)", (action.operation, run["attempt"], action.marker))
                sql("UPDATE runs SET state='active', pending=NULL, deadline=NULL WHERE attempt=?", (run["attempt"],))
                return action.operation
            self.ledger._fence(run["attempt"])
        raise Denied("expired-approval")


def release(ledger, scope, identity, reviewer, artifact, recipient):
    """Record a single human disposition. No external delivery is performed."""
    reviewer.check("release-artifact-to-recipient")
    require(scope["mode"] == "H" and reviewer.principal in scope["scan"]["reviewers"]
            and re.fullmatch("[0-9a-f]{64}", artifact) and recipient in scope["scan"]["recipients"], "invalid-release")
    with ledger.transaction() as sql:
        run = ledger._current(scope, identity, "active")
        require(sql("INSERT OR IGNORE INTO releases VALUES (?,?,?,?)",
                    (run["attempt"], artifact, recipient, reviewer.principal)).rowcount, "replay")
