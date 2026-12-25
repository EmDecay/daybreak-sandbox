from services.control.policy import Denied
from services.gateway.receiver import Action, Receiver
from services.runner.broker import finish, reserve
from tests.fixtures import END, Lab, eligible, lease, make_scope


class Broker(Lab):
    def launch(self, **limits):
        scope = make_scope(self.policy, "A")
        scope["limits"].update(limits)
        identity = eligible(scope)
        self.ledger.authorize_autonomy(scope, identity, END)
        self.ledger.reserve(scope, identity)
        self.ledger.activate(scope, identity, inventory_receipt="ack")
        self.scope, self.identity, self.monitor = scope, identity, lease(scope)

    def submit(self, name):
        return reserve(self.ledger, self.monitor, self.scope, self.identity, name,
                       tokens=32, volume=256, cost_micros=20)

    def complete(self, request, status):
        return finish(self.ledger, self.monitor, self.scope, self.identity, request, status)

    def test_duplicate_before_limit_and_late_result(self):
        self.launch(parallel=1)
        self.submit("first")
        with self.assertRaisesRegex(Denied, "duplicate"):
            self.submit("first")
        self.assertTrue(self.ledger.revalidate(self.scope, self.identity))
        self.monitor.stop()
        self.assertFalse(self.complete("first", "completed"))
        self.assertFalse(self.ledger.revalidate(self.scope, self.identity))

    def test_project_request_and_late_block(self):
        self.launch()
        body = self.submit("first")
        self.assertEqual(body["access_programs"], {"cyber": "daybreak_red"})
        self.assertFalse(body["tools"] or body["store"] or body["parallel_tool_calls"])
        self.assertTrue(self.complete("first", "completed"))
        self.assertFalse(self.complete("first", "completed"))
        with self.assertRaisesRegex(Denied, "duplicate"):
            self.submit("first")
        self.submit("second")
        self.assertFalse(self.complete("first", "misalignment_policy_violation"))
        self.assertFalse(self.complete("second", "completed"))
        with self.assertRaisesRegex(Denied, "inactive"):
            self.submit("retry")

    def test_successful_completion_keeps_human_decision_paused(self):
        for approved in (False, True):
            with self.subTest(approved=approved):
                self.launch(parallel=2)
                self.submit("first")
                receiver = Receiver(self.ledger, self.monitor)
                action = Action("change", "app", "fixture", "set-marker", "healthy")
                approval = f"approval-{approved}"
                receiver.request(self.scope, self.identity, action, END)
                if approved:
                    receiver.approve(self.scope, self.identity, action, self.identity.actor, approval)
                self.assertFalse(self.complete("first", "completed"))
                self.assertTrue(self.ledger.revalidate(self.scope, self.identity))
                with self.assertRaisesRegex(Denied, "inactive"):
                    self.submit("too-early")
                if not approved:
                    receiver.approve(self.scope, self.identity, action, self.identity.actor, approval)
                self.assertEqual(receiver.commit(self.scope, self.identity, action, approval), "change")
                self.submit("after-commit")
                self.submit("parallel-after-commit")
                self.assertTrue(self.complete("after-commit", "completed"))

    def test_provider_block_fences_approved_operation(self):
        self.launch(parallel=2)
        self.submit("first")
        receiver = Receiver(self.ledger, self.monitor)
        action = Action("change", "app", "fixture", "set-marker", "healthy")
        receiver.request(self.scope, self.identity, action, END)
        receiver.approve(self.scope, self.identity, action, self.identity.actor, "approval")
        self.assertFalse(self.complete("first", "misalignment_policy_violation"))
        with self.assertRaisesRegex(Denied, "inactive"):
            receiver.commit(self.scope, self.identity, action, "approval")
        with self.assertRaisesRegex(Denied, "inactive"):
            self.submit("retry")
        self.assertEqual(self.ledger.db.execute("SELECT count(*) FROM markers").fetchone()[0], 0)

    def test_each_reservation_limit(self):
        from services.control.ledger import CLEANUP
        from tests.fixtures import SECURITY
        for key, value in dict(tokens=32, bytes=256, costMicros=20, turns=1, requests=1, parallel=1).items():
            with self.subTest(limit=key):
                self.launch(**{key: value})
                self.submit(key)
                attempt = self.scope["attempt"]
                if key != "parallel":
                    self.complete(key, "completed")
                with self.assertRaisesRegex(Denied, "budget-exhausted"):
                    self.submit("over")
                self.assertFalse(self.ledger.revalidate(self.scope, self.identity))
                self.ledger.close(SECURITY, attempt, dict.fromkeys(CLEANUP, "verified"))
