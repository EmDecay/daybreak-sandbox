from concurrent.futures import ThreadPoolExecutor
from dataclasses import replace
from datetime import timedelta
from threading import Barrier
from uuid import uuid4

from services.control.policy import Actor, Denied
from services.gateway.receiver import Action, Receiver
from services.control.ledger import Ledger
from tests.fixtures import END, SECURITY, POOLS, Lab, lease


class ReceiverTests(Lab):
    def setUp(self):
        super().setUp()
        self.run = self.start("A", remote=True)
        self.gate = Receiver(self.ledger, lease(self.run[0]))
        self.change = Action("op", "staging", "fixture", "set-marker", "new")
        self.human = self.run[1].actor

    def effects(self):
        return self.ledger.db.execute("SELECT count(*) FROM markers").fetchone()[0]

    def queue(self):
        self.assertEqual(self.gate.request(*self.run, self.change, END), "waiting")
        self.gate.approve(*self.run, self.change, self.human, "yes")

    def test_local_and_remote(self):
        for run in (self.run, self.start("S")):
            gate = Receiver(self.ledger, lease(run[0]))
            for target in (["app", "staging"] if run is self.run else ["app"]):
                op = str(uuid4())
                change = replace(self.change, target=target, operation=op)
                read = Action("read-"+op, target, "fixture", "health")
                self.assertEqual(gate.request(*run, read), "healthy")
                with self.assertRaisesRegex(Denied, "no-approval"):
                    gate.commit(*run, change, op)
                gate.request(*run, change, END)
                with self.assertRaisesRegex(Denied, "inactive"):
                    gate.request(*run, read)
                with self.assertRaisesRegex(Denied, "wrong-approver"):
                    gate.approve(*run, change, Actor("peer", "analyst"), op)
                with self.assertRaisesRegex(Denied, "changed-action"):
                    gate.approve(*run, replace(change, marker="newer"), run[1].actor, op)
                gate.approve(*run, change, run[1].actor, op)
                with self.assertRaisesRegex(Denied, "no-approval"):
                    gate.commit(*run, replace(change, marker="newer"), op)
                gate.commit(*run, change, op)
                with self.assertRaisesRegex(Denied, "no-approval"):
                    gate.commit(*run, change, op)
        self.assertEqual(self.effects(), 3)

    def test_stop_wins(self):
        self.queue()
        self.connect().stop(SECURITY, self.run[0]["attempt"])
        with self.assertRaisesRegex(Denied, "inactive"):
            self.gate.commit(*self.run, self.change, "yes")
        self.assertEqual(self.effects(), 0)

    def test_commit_wins_and_lost_receipt(self):
        self.queue()
        self.gate.commit(*self.run, self.change, "yes")
        self.connect().stop(SECURITY, self.run[0]["attempt"])
        with self.assertRaisesRegex(Denied, "inactive"):
            self.gate.commit(*self.run, self.change, "yes")
        self.assertEqual(self.effects(), 1)
        self.assertEqual(self.ledger._get(self.run[0]["attempt"])["state"], "quarantined")

    def test_racing_commit(self):
        self.queue()
        barrier = Barrier(2, timeout=5)

        def commit():
            db = Ledger(self.path, self.policy, POOLS, clock=lambda: self.now)
            try:
                barrier.wait()
                return Receiver(db, self.gate.monitor).commit(*self.run, self.change, "yes")
            except Denied as exc:
                return str(exc)
            finally:
                db.db.close()

        with ThreadPoolExecutor(max_workers=2) as pool:
            futures = [pool.submit(commit) for _ in range(2)]
            self.assertCountEqual([f.result() for f in futures], ["op", "no-approval"])
        self.assertEqual(self.effects(), 1)

    def test_timeout_stops_without_effect(self):
        self.gate.request(*self.run, self.change, "2026-12-24T00:00:01Z")
        self.now += timedelta(seconds=1)
        self.assertFalse(self.ledger.revalidate(*self.run))
        with self.assertRaisesRegex(Denied, "inactive"):
            self.gate.approve(*self.run, self.change, self.human, "yes")
        self.assertEqual(self.effects(), 0)

    def test_approved_operation_expires_across_restart(self):
        deadline = "2026-12-24T00:00:01Z"
        self.gate.request(*self.run, self.change, deadline)
        self.gate.approve(*self.run, self.change, self.human, "yes")
        self.now += timedelta(seconds=1)
        restarted = self.connect()
        receiver = Receiver(restarted, self.gate.monitor)
        with self.assertRaisesRegex(Denied, "expired-approval"):
            receiver.commit(*self.run, self.change, "yes")
        self.assertEqual(self.effects(), 0)
        self.now -= timedelta(seconds=1)
        self.assertFalse(self.connect().revalidate(*self.run))
        self.assertEqual(restarted._get(self.run[0]["attempt"])["state"], "quarantined")

    def test_revalidation_fences_expired_approved_operation(self):
        self.gate.request(*self.run, self.change, "2026-12-24T00:00:01Z")
        self.gate.approve(*self.run, self.change, self.human, "yes")
        self.now += timedelta(seconds=1)
        self.assertFalse(self.connect().revalidate(*self.run))
        self.assertEqual(self.ledger._get(self.run[0]["attempt"])["state"], "quarantined")
        self.assertEqual(self.effects(), 0)

    def test_scope_and_approval_expiring_together_fences(self):
        self.queue()
        self.now += timedelta(minutes=10)
        with self.assertRaisesRegex(Denied, "expired-approval"):
            self.gate.commit(*self.run, self.change, "yes")
        self.assertEqual(self.connect()._get(self.run[0]["attempt"])["state"], "quarantined")
        self.assertEqual(self.effects(), 0)

    def test_unsupported_or_lost_lease(self):
        for field in (dict(target="unknown"), dict(method="send"), dict(tool="unknown")):
            with self.assertRaisesRegex(Denied, "outside-scope"):
                self.gate.request(*self.run, replace(self.change, **field), END)
        self.queue()
        self.gate.monitor.stop()
        with self.assertRaisesRegex(Denied, "no-lease"):
            self.gate.commit(*self.run, self.change, "yes")
        self.assertEqual(self.effects(), 0)

    def test_fixture_requests_consume_the_attempt_budget(self):
        for i in range(self.run[0]["limits"]["requests"]):
            self.gate.request(*self.run, Action(f"read-{i}", "app", "fixture", "health"))
        with self.assertRaisesRegex(Denied, "budget-exhausted"):
            self.gate.request(*self.run, self.change, END)
        self.assertFalse(self.ledger.revalidate(*self.run))

    def test_operation_ids_are_isolated_between_attempts(self):
        peer = self.start("S", "peer")
        other = Receiver(self.ledger, lease(peer[0]))
        change = replace(self.change, target="app")
        self.queue()
        other.request(*peer, change, END)
        other.approve(*peer, change, peer[1].actor, "peer-approval")
        with self.assertRaisesRegex(Denied, "no-approval"):
            other.commit(*peer, change, "yes")
        self.gate.commit(*self.run, self.change, "yes")
        other.commit(*peer, change, "peer-approval")
        self.assertEqual(self.effects(), 2)
