from dataclasses import replace
from datetime import timedelta

from services.control.policy import Actor, Denied, digest
from services.gateway.receiver import Action, Receiver, release
from tests.fixtures import END, SECURITY, Lab, eligible, lease, make_scope


class Authority(Lab):
    def test_consent_is_distinct_bound_and_single_use(self):
        scope = make_scope(self.policy, "A")
        identity = eligible(scope)
        with self.assertRaisesRegex(Denied, "missing-consent"):
            self.ledger.reserve(scope, identity)
        with self.assertRaisesRegex(Denied, "role-denied"):
            self.ledger.authorize_autonomy(scope, replace(identity, actor=Actor("bot", "platform")), END)
        supervised = make_scope(self.policy, "S")
        with self.assertRaisesRegex(Denied, "invalid-consent"):
            self.ledger.authorize_autonomy(supervised, eligible(supervised), END)
        self.ledger.authorize_autonomy(scope, identity, END)
        with self.assertRaisesRegex(Denied, "duplicate-consent"):
            self.ledger.authorize_autonomy(scope, identity, END)
        altered = scope | {"target": "different"}
        with self.assertRaisesRegex(Denied, "missing-consent"):
            self.ledger.reserve(altered, eligible(altered))
        self.ledger.reserve(scope, identity)
        with self.assertRaisesRegex(Denied, "replay"):
            self.ledger.reserve(scope, identity)

    def test_expired_or_withdrawn_consent(self):
        for removed in (False, True):
            self.now = self.now.replace(second=0)
            scope = make_scope(self.policy, "A")
            identity = eligible(scope)
            self.ledger.authorize_autonomy(scope, identity, "2026-12-24T00:00:01Z")
            if removed:
                self.ledger.revoke(scope["operator"], {"A"})
                with self.assertRaisesRegex(Denied, "withdrawn"):
                    self.ledger.reserve(scope, identity)
                self.ledger.revoke(scope["operator"], {"A"}, replacement_revision="reinstated")
                identity = replace(identity, revision="reinstated")
            else:
                self.now += timedelta(seconds=1)
            with self.assertRaisesRegex(Denied, "missing-consent"):
                self.ledger.reserve(scope, identity)

    def test_direct_and_group_loss(self):
        peer = self.start("S", "unaffected")
        for source in ("direct", "inherited"):
            scope, identity = self.start("A", source)
            hosted = self.start("H", source)
            receiver = Receiver(self.ledger, lease(scope))
            change = Action("op", "app", "fixture", "set-marker", "one")
            receiver.request(scope, identity, change, END)
            if source == "direct":
                self.assertCountEqual(self.ledger.revoke(source, {"A", "H"}),
                                      [scope["attempt"], hosted[0]["attempt"]])
            else:
                for run, user in [(scope, identity), hosted]:
                    self.assertFalse(self.ledger.revalidate(run, replace(user, revision="new-group")))
            with self.assertRaisesRegex(Denied, "inactive"):
                receiver.approve(scope, identity, change, identity.actor, "yes")
            self.assertEqual(self.ledger._get(hosted[0]["attempt"])["state"], "freeze-required")
            self.assertFalse(self.ledger.revalidate(*hosted))
            self.assertFalse(self.ledger.revalidate(scope, identity))
            self.assertTrue(self.ledger.revalidate(*peer))
            from services.control.ledger import CLEANUP
            self.ledger.close(SECURITY, scope["attempt"], dict.fromkeys(CLEANUP, "verified"))

    def test_manual_release_and_hosted_freeze(self):
        hosted = self.start("H")
        peer = self.start("S")
        reviewer = Actor("reviewer", "reviewer")
        artifact = digest("synthetic")
        for actor in (hosted[1].actor, Actor("other", "reviewer")):
            with self.assertRaises(Denied):
                release(self.ledger, *hosted, actor, artifact, "internal")
        with self.assertRaisesRegex(Denied, "invalid-release"):
            release(self.ledger, *hosted, reviewer, artifact, "outside")
        release(self.ledger, *hosted, reviewer, artifact, "internal")
        with self.assertRaisesRegex(Denied, "replay"):
            release(self.ledger, *hosted, reviewer, artifact, "internal")
        self.assertEqual([tuple(row) for row in self.ledger.db.execute(
            "SELECT artifact, recipient FROM releases")], [(artifact, "internal")])
        self.ledger.freeze(SECURITY, "H")
        for role in ("owner", "editor", "admin"):
            with self.assertRaisesRegex(Denied, "role-denied"):
                self.ledger.reopen(Actor("actor", role), "checked", "H")
        with self.assertRaisesRegex(Denied, "inactive"):
            release(self.ledger, *hosted, reviewer, artifact, "different")
        self.assertTrue(self.ledger.revalidate(*peer))

    def test_revoked_snapshot_cannot_authorize_fresh_work(self):
        for mode in "HSA":
            scope = make_scope(self.policy, mode)
            snapshot = eligible(scope)
            self.ledger.revoke(scope["operator"], {mode})
            with self.assertRaisesRegex(Denied, "withdrawn"):
                self.ledger.reserve(scope, snapshot)
            if mode == "A":
                with self.assertRaisesRegex(Denied, "withdrawn"):
                    self.ledger.authorize_autonomy(scope, snapshot, END)
            self.ledger.revoke(scope["operator"], {mode}, replacement_revision="new")
            with self.assertRaisesRegex(Denied, "withdrawn"):
                self.ledger.reserve(scope, snapshot)
            current = replace(snapshot, revision="new")
            if mode == "A":
                self.ledger.authorize_autonomy(scope, current, END)
            self.ledger.reserve(scope, current)

    def test_delayed_sweep_and_watchdog(self):
        self.ledger.freeze(SECURITY)
        self.ledger.reopen(SECURITY, "reconciled")
        active = self.start("A")
        peer = self.start("S", "peer")
        self.ledger._sweep("SA", 2)
        self.assertTrue(self.ledger.revalidate(*active))
        with self.assertRaisesRegex(Denied, "role-denied"):
            self.ledger.fault(peer[1].actor, active[0]["attempt"])
        self.ledger.fault(Actor("monitor", "watchdog"), active[0]["attempt"])
        self.assertFalse(self.ledger.revalidate(*active))
        self.assertTrue(self.ledger.revalidate(*peer))

    def test_denied_provisioning_requires_later_preflight(self):
        scope = make_scope(self.policy, "S")
        pending = eligible(scope)
        for check in ("preflight", "host-enrollment", "boundary-checks"):
            del pending.receipts[check]
        self.ledger.reserve(scope, pending)
        self.assertTrue(self.ledger.revalidate(scope, pending))
        with self.assertRaisesRegex(Denied, "missing:boundary-checks"):
            self.ledger.activate(scope, pending, inventory_receipt="record")
        self.ledger.activate(scope, eligible(scope), inventory_receipt="record")

    def test_consent_expiry_during_launch(self):
        scope = make_scope(self.policy, "A")
        user = eligible(scope)
        self.ledger.authorize_autonomy(scope, user, "2026-12-24T00:00:01Z")
        self.ledger.reserve(scope, user)
        self.now += timedelta(seconds=1)
        with self.assertRaisesRegex(Denied, "expired-consent"):
            self.ledger.activate(scope, user, inventory_receipt="record")
