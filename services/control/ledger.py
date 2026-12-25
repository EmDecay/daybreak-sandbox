"""Single-host reference authority. Each connection opens the same protected file.

The transaction also owns the inert receiver's effect. A network call under
this lock would NOT give a remote system equivalent ordering.
"""

import ipaddress
import sqlite3
from contextlib import contextmanager
from datetime import UTC, datetime

from .policy import Denied, reference, require, utc

TABLES = """
CREATE TABLE IF NOT EXISTS admission (
  id TEXT PRIMARY KEY, epoch INTEGER NOT NULL, frozen INTEGER NOT NULL
);
INSERT OR IGNORE INTO admission VALUES ('SA',1,0),('H',1,0);
CREATE TABLE IF NOT EXISTS membership (
  principal TEXT, mode TEXT, revision TEXT, PRIMARY KEY(principal,mode)
);
CREATE TABLE IF NOT EXISTS consents (
  attempt TEXT PRIMARY KEY, scope TEXT, revision TEXT, epoch INTEGER, expires TEXT, operator TEXT, revoked INTEGER DEFAULT 0
);
CREATE TABLE IF NOT EXISTS runs (
  attempt TEXT PRIMARY KEY, run TEXT UNIQUE, operator TEXT, mode TEXT, scope TEXT,
  revision TEXT, epoch INTEGER, generation INTEGER DEFAULT 1, state TEXT,
  cidr TEXT UNIQUE, pending TEXT, deadline TEXT
);
CREATE TABLE IF NOT EXISTS operations (
  id TEXT, attempt TEXT, binding TEXT, approval TEXT UNIQUE,
  epoch INTEGER, generation INTEGER, expires TEXT, committed INTEGER DEFAULT 0, PRIMARY KEY(attempt,id)
);
CREATE TABLE IF NOT EXISTS enrollment (
  attempt TEXT, instance TEXT UNIQUE, role TEXT, image TEXT, key_digest TEXT UNIQUE,
  deadline TEXT, challenge TEXT UNIQUE, receipt TEXT UNIQUE, PRIMARY KEY(attempt,role)
);
CREATE TABLE IF NOT EXISTS reservations (
  request TEXT, attempt TEXT, tokens INTEGER, bytes INTEGER, cost INTEGER,
  pending INTEGER DEFAULT 1, turn INTEGER DEFAULT 1, PRIMARY KEY(attempt,request)
);
CREATE TABLE IF NOT EXISTS markers (operation TEXT, attempt TEXT, marker TEXT, PRIMARY KEY(attempt,operation));
CREATE TABLE IF NOT EXISTS releases (attempt TEXT, artifact TEXT, recipient TEXT,
  reviewer TEXT, PRIMARY KEY(attempt,artifact,recipient));
"""

CLEANUP = frozenset({
    "inventory-empty", "jobs-ended", "sessions-closed", "revocation-proven",
    "receivers-quiet", "effects-reconciled", "target-reset", "evidence-complete",
})
PAUSED = ("waiting", "approved")


class Ledger:
    def __init__(self, path, policy, cidrs, clock=lambda: datetime.now(UTC)):
        networks = [ipaddress.IPv4Network(c) for c in cidrs]
        private = [ipaddress.IPv4Network(c) for c in ("10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16")]
        require(networks and len(set(networks)) == len(networks) and all(
            n.prefixlen == 24 and any(n.subnet_of(pool) for pool in private) for n in networks
        ), "invalid-pool")
        self.cidrs = tuple(map(str, networks))
        self.policy, self.clock = policy, clock
        self.db = sqlite3.connect(path, isolation_level=None)
        self.db.row_factory = sqlite3.Row
        self.db.executescript(TABLES)

    @contextmanager
    def transaction(self):
        with self.db:
            self.db.execute("BEGIN IMMEDIATE")
            yield self.db.execute

    def _epoch(self, mode):
        epoch, frozen = self.db.execute(
            "SELECT epoch, frozen FROM admission WHERE id=?", ("H" if mode == "H" else "SA",)
        ).fetchone()
        require(not frozen, "frozen")
        return epoch

    def _admit(self, scope, identity, now, *, provisioning=False):
        binding = self.policy.admit(scope, identity, now, provisioning=provisioning)
        record = self.db.execute("SELECT revision FROM membership WHERE principal=? AND mode=?",
                                 (identity.actor.principal, scope["mode"])).fetchone()
        require(record is None or record["revision"] == identity.revision, "withdrawn")
        return binding

    def authorize_autonomy(self, scope, identity, expires):
        with self.transaction() as sql:
            now = self.clock()
            binding = self._admit(scope, identity, now, provisioning=True)
            identity.actor.check("authorize-own-autonomy")
            require(scope["mode"] == "A" and now < utc(expires) <= utc(scope["expires"]),
                    "invalid-consent")
            require(sql("INSERT OR IGNORE INTO consents VALUES (?,?,?,?,?,?,0)",
                        (scope["attempt"], binding, identity.revision, self._epoch("A"), expires, scope["operator"])
                        ).rowcount, "duplicate-consent")

    def reserve(self, scope, identity):
        with self.transaction() as sql:
            now = self.clock()
            binding = self._admit(scope, identity, now, provisioning=True)
            epoch = self._epoch(scope["mode"])
            attempt, mode = scope["attempt"], scope["mode"]
            if mode == "A":
                consent = sql("SELECT * FROM consents WHERE attempt=?", (attempt,)).fetchone()
                require(consent and not consent["revoked"] and consent["scope"] == binding and consent["epoch"] == epoch
                        and consent["revision"] == identity.revision and now < utc(consent["expires"]),
                        "missing-consent")
            cidr = None
            if mode != "H":
                used = {r[0] for r in sql("SELECT cidr FROM runs WHERE cidr IS NOT NULL")}
                cidr = next((c for c in self.cidrs if c not in used), None)
                require(cidr and len(used) < len(self.cidrs), "capacity")
            require(sql("""INSERT OR IGNORE INTO runs
                        (attempt,run,operator,mode,scope,revision,epoch,state,cidr)
                        VALUES (?,?,?,?,?,?,?,'reserved',?)""",
                        (attempt, scope["run"], scope["operator"], mode, binding,
                         identity.revision, epoch, cidr)).rowcount, "replay")
            return cidr

    def _get(self, attempt):
        run = self.db.execute("SELECT * FROM runs WHERE attempt=?", (attempt,)).fetchone()
        require(run, "unknown-attempt")
        return run

    def _current(self, scope, identity, *states, provisioning=False):
        run = self._get(scope["attempt"])
        require(run["state"] in states and run["epoch"] == self._epoch(run["mode"]), "inactive")
        binding = self._admit(scope, identity, self.clock(), provisioning=provisioning)
        require(binding == run["scope"] and identity.revision == run["revision"], "stale")
        return run

    def _check_decision_deadline(self, run):
        if run["state"] in PAUSED:
            require(self.clock() < utc(run["deadline"]), "expired-approval")

    @contextmanager
    def decision_transaction(self, attempt):
        with self.transaction() as sql:
            run = self._get(attempt)
            try:
                self._check_decision_deadline(run)
            except Denied:
                self._fence(attempt)
            else:
                yield sql
                return
        # Report expiry after the fence commits, even if the scope expired too.
        raise Denied("expired-approval")

    def activate(self, scope, identity, *, inventory_receipt):
        with self.transaction() as sql:
            run = self._current(scope, identity, "reserved")
            require(reference(inventory_receipt), "missing-inventory")
            if run["mode"] == "A":
                consent = sql("SELECT expires FROM consents WHERE attempt=? AND revoked=0",
                              (run["attempt"],)).fetchone()
                require(consent and self.clock() < utc(consent[0]), "expired-consent")
            sql("UPDATE runs SET state='active' WHERE attempt=?", (run["attempt"],))

    def _charge(self, run, limits, request, *, volume, tokens=0, cost=0, inference=False, pending=False):
        """Share the attempt budget across the broker and the fixture under the same lock."""
        attempt = run["attempt"]
        sql = self.db.execute
        require(not sql("SELECT 1 FROM reservations WHERE request=? AND attempt=?",
                        (request, attempt)).fetchone(), "duplicate")
        calls, active, used, size, spend, turns = sql(
            """SELECT count(*),total(pending),total(tokens),total(bytes),total(cost),total(turn)
               FROM reservations WHERE attempt=?""", (attempt,)
        ).fetchone()
        if (calls >= limits["requests"] or turns + inference > limits["turns"]
                or active >= limits["parallel"] or used + tokens > limits["tokens"]
                or size + volume > limits["bytes"] or spend + cost > limits["costMicros"]):
            self._fence(attempt)
            return False
        sql("INSERT INTO reservations VALUES (?,?,?,?,?,?,?)",
            (request, attempt, tokens, volume, cost, pending, inference))
        return True

    def _fence(self, attempt):
        self.db.execute("""UPDATE runs SET state=CASE mode WHEN 'H' THEN 'freeze-required'
                          ELSE 'quarantined' END, generation=generation+1, pending=NULL
                          WHERE attempt=? AND state IN ('active','reserved','waiting','approved')""",
                        (attempt,))

    def stop(self, actor, attempt):
        with self.transaction():
            run = self._get(attempt)
            actor.check("stop-own" if actor.role == "analyst" and
                        actor.principal == run["operator"] else "stop-any")
            self._fence(attempt)

    def fault(self, actor, attempt):
        actor.check("stop-on-fault")
        with self.transaction():
            self._get(attempt)
            self._fence(attempt)

    def freeze(self, actor, domain="SA"):
        actor.check("freeze")
        with self.transaction() as sql:
            require(domain in ("H", "SA"), "unknown-domain")
            sql("UPDATE admission SET frozen=1, epoch=epoch+1 WHERE id=?", (domain,))
            epoch = sql("SELECT epoch FROM admission WHERE id=?", (domain,)).fetchone()[0]
        self._sweep(domain, epoch)

    def _sweep(self, domain, epoch):
        # Commit the admission fence even if subsequent enumeration fails.
        with self.transaction() as sql:
            for row in sql("SELECT attempt FROM runs WHERE instr(?, mode)>0 AND epoch<?", (domain, epoch)).fetchall():
                self._fence(row[0])

    def reopen(self, actor, reconciliation, domain="SA"):
        actor.check("reopen")
        require(reference(reconciliation), "missing-reconciliation")
        with self.transaction() as sql:
            outstanding = sql("""SELECT 1 FROM runs WHERE instr(?, mode)>0
                              AND state IN ('active','reserved','waiting','approved')""", (domain,)).fetchone()
            require(not outstanding, "pending-fence")
            require(sql("UPDATE admission SET frozen=0 WHERE frozen=1 AND id=?", (domain,)).rowcount, "not-frozen")

    def revoke(self, principal, modes, *, replacement_revision=None):
        """Trusted IAM change feed. Return work requiring external cancellation."""
        with self.transaction() as sql:
            require(reference(principal) and modes and set(modes) <= set("HSA"), "invalid-change")
            require(replacement_revision is None or reference(replacement_revision), "invalid-revision")
            for mode in modes:
                sql("INSERT OR REPLACE INTO membership VALUES (?,?,?)",
                    (principal, mode, replacement_revision))
            if "A" in modes:
                sql("UPDATE consents SET revoked=1 WHERE operator=?", (principal,))
            rows = sql("SELECT * FROM runs WHERE operator=? AND state!='closed'",
                       (principal,)).fetchall()
            affected = [r["attempt"] for r in rows if r["mode"] in modes]
            for attempt in affected:
                self._fence(attempt)
            return affected

    def revalidate(self, scope, identity):
        with self.transaction():
            run = self._get(scope["attempt"])
            try:
                require(run["state"] in ("active", "reserved", *PAUSED), "inactive")
                self._current(scope, identity, run["state"], provisioning=run["state"] == "reserved")
                self._check_decision_deadline(run)
            except Denied:
                self._fence(run["attempt"])
                return False
            return True

    def close(self, actor, attempt, receipts):
        actor.check("reconcile")
        with self.transaction() as sql:
            run = self._get(attempt)
            require(run["state"] in ("quarantined", "freeze-required"), "not-fenced")
            checks = CLEANUP if run["mode"] != "H" else {"terminal", "triggers-off", "retention", "isolation"}
            require(all(reference(receipts.get(k)) for k in checks), "unproven-cleanup")
            sql("DELETE FROM markers WHERE attempt=?", (attempt,))
            sql("UPDATE runs SET state='closed', cidr=NULL WHERE attempt=?", (attempt,))
