"""Inert synthetic inputs. Never use these as tenant attestations."""

from datetime import UTC, datetime
from tempfile import TemporaryDirectory
from unittest import TestCase
from uuid import uuid4

from services.control.ledger import Ledger
from services.control.policy import Actor, Eligibility, Policy, digest, required_checks
from services.monitor import LeaseMonitor

START = "2026-12-24T00:00:00Z"
END = "2026-12-24T00:10:00Z"
SECURITY = Actor("responder", "security")
POOLS = ("10.2.0.0/24", "10.2.1.0/24")


def organization():
    return {
        "version": 1, "organization": "fixture",
        "H": dict(workspace="team", repository="private", grant="hosted", owner="admin", expires=END),
        "S": dict(workspace="team", model="signed-in", grant="supervised", owner="admin", expires=END),
        "A": dict(project="dedicated", program="daybreak_red", model="gpt-6.2-cyber",
                  grant="autonomous", owner="api-owner", expires=END),
    }


def make_scope(policy, mode, operator="analyst-one"):
    scope = dict(
        version=1, run=str(uuid4()), attempt=str(uuid4()), operator=operator, mode=mode,
        organization="fixture", authorization="permit", start=START, expires=END,
        policy=policy.revision, account="isolated", target="app", exclusions=["production"],
        data=["synthetic"], actions=["health", "set-marker"], tools=["fixture"],
        evidence=["gateway", "collector"], stop=["control-loss"], disclosure="reviewer",
        remediation="maintainer", limits=dict(seconds=600, requests=10, turns=5, parallel=1,
                                             tokens=1024, bytes=4096, costMicros=1000),
    )
    if mode == "H":
        scope.update(workspace="team", target="private", actions=["scan"], tools=["hosted"],
                     scan=dict(type="scheduled", paths=["src/"], revision="rev",
                               reviewers=["reviewer"], recipients=["internal", "different"], restricted=False))
    else:
        scope["image"] = "a" * 64
        if mode == "S":
            scope.update(workspace="team", model="signed-in")
        else:
            scope.update(project="dedicated", program="daybreak_red", model="gpt-6.2-cyber")
    return scope


def eligible(scope):
    return Eligibility(
        Actor(scope["operator"], "analyst"), "membership-v1", frozenset(scope["mode"]),
        organization()[scope["mode"]]["grant"], digest(scope),
        {name: ("verified-" + name, scope["expires"]) for name in required_checks(scope)}
    )


def lease(scope):
    monitor = LeaseMonitor(scope["run"], scope["attempt"], scope["mode"],
                           human_max_age_ns=15_000_000_000, clock_tolerance_ns=0,
                           remote="remote" in scope, clock=lambda: 10)
    for challenge in monitor.issue():
        if not monitor.acknowledge(challenge.source, challenge, sequence=1, observed_ns=10,
                                   uncertainty_ns=0, healthy=True):
            raise AssertionError(challenge.source)
    return monitor


class Lab(TestCase):
    def setUp(self):
        self.now = datetime(2026, 12, 24, tzinfo=UTC)
        self.policy = Policy(organization(), {m: True for m in "HSA"})
        directory = TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.path = directory.name + "/runs.db"
        self.ledger = self.connect()

    def connect(self, pools=POOLS):
        ledger = Ledger(self.path, self.policy, pools, clock=lambda: self.now)
        self.addCleanup(ledger.db.close)
        return ledger

    def start(self, mode, operator="analyst-one", *, remote=False, activate=True):
        scope = make_scope(self.policy, mode, operator)
        if remote:
            scope["remote"] = "staging"
        identity = eligible(scope)
        if mode == "A":
            self.ledger.authorize_autonomy(scope, identity, END)
        self.ledger.reserve(scope, identity)
        if activate:
            self.ledger.activate(scope, identity, inventory_receipt="independent")
        return scope, identity
