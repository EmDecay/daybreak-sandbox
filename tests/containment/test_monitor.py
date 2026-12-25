"""Synthetic timelines for the local lease boundary. No network or wall-clock sleeps."""

import unittest
from dataclasses import replace

from services.monitor import LeaseMonitor


SECOND = 1_000_000_000
MACHINE_SOURCES = {
    "execution", "review", "model-gateway", "target-requests", "target-sign-ins",
    "credential-use", "policy", "eligibility", "durable-evidence",
}


class MonitorTests(unittest.TestCase):
    def setUp(self):
        self.now = 100 * SECOND

    def monitor(self, **overrides):
        settings = dict(run_id="run-1", attempt_id="attempt-1", mode="S", remote=False,
                        human_max_age_ns=30 * SECOND, clock_tolerance_ns=100,
                        clock=lambda: self.now)
        return LeaseMonitor(**(settings | overrides))

    def answer(self, monitor, challenge, **overrides):
        receipt = dict(source=challenge.source, challenge=challenge, sequence=1,
                       observed_ns=self.now, uncertainty_ns=0, healthy=True)
        return monitor.acknowledge(**(receipt | overrides))

    def complete(self, monitor, sequence=1, omit=None):
        challenges = monitor.issue()
        self.assertTrue(challenges)
        for challenge in challenges:
            if challenge.source != omit:
                self.assertTrue(self.answer(monitor, challenge, sequence=sequence))

    def assert_stopped(self, monitor):
        self.assertFalse(monitor.dispatch_allowed())
        self.assertEqual(monitor.issue(), ())

    def test_no_hosted_mode_or_implicit_limits(self):
        for field, values in {
            "mode": ("H", ""), "run_id": (" ", None), "attempt_id": ("", None),
            "human_max_age_ns": (None, 0, -1, True, float("inf")),
            "clock_tolerance_ns": (None, -1, True, float("nan")), "remote": (None, 0),
        }.items():
            for value in values:
                with self.subTest(field=field, value=value), self.assertRaises(ValueError):
                    self.monitor(**{field: value})

    def test_each_source_and_role_specific_human_channel_required(self):
        for mode, human in (("S", "managed-workstation"), ("A", "duty-channel")):
            for remote in (False, True):
                expected = MACHINE_SOURCES | {human} | ({"remote"} if remote else set())
                challenges = self.monitor(mode=mode, remote=remote).issue()
                self.assertEqual({c.source for c in challenges}, expected)
                self.assertEqual(len({c.nonce for c in challenges}), len(expected))
                for missing in expected:
                    with self.subTest(mode=mode, missing=missing):
                        monitor = self.monitor(mode=mode, remote=remote)
                        self.complete(monitor, omit=missing)
                        self.assertFalse(monitor.dispatch_allowed())
                        self.assertIsNone(monitor.expires_ns)

    def test_no_lease_extension_for_network_delay_or_partial_renewal(self):
        monitor = self.monitor()
        issued = self.now
        challenges = monitor.issue()
        self.now += 4 * SECOND
        for challenge in challenges:
            self.assertTrue(self.answer(monitor, challenge, observed_ns=issued + SECOND,
                                        uncertainty_ns=100))
        self.assertTrue(monitor.dispatch_allowed())
        self.assertEqual(monitor.expires_ns, issued + 15 * SECOND)
        for sequence in (2, 3):
            self.now = issued + (sequence - 1) * 5 * SECOND
            self.complete(monitor, sequence, omit="durable-evidence")
        self.now = issued + 15 * SECOND - 1
        self.assertTrue(monitor.dispatch_allowed())
        self.now += 1
        self.assert_stopped(monitor)

    def test_complete_renewal_and_partitioned_endpoint_expire_independently(self):
        gateway, supervisor = self.monitor(), self.monitor()
        self.complete(gateway)
        self.complete(supervisor)
        for seq in (2, 3, 4):
            self.now += 5 * SECOND
            self.complete(gateway, seq)
        self.assert_stopped(supervisor)
        self.assertTrue(gateway.dispatch_allowed())

    def test_human_signal_age_and_explicit_loss_are_independent_of_machine_health(self):
        supervised = self.monitor()
        autonomous = self.monitor(mode="A", run_id="run-2", human_max_age_ns=7 * SECOND)
        for monitor in (supervised, autonomous):
            self.complete(monitor)
            self.assertTrue(monitor.dispatch_allowed())
        self.now += 5 * SECOND
        lock = next(c for c in supervised.issue() if c.source == "managed-workstation")
        self.assertFalse(self.answer(supervised, lock, sequence=2, healthy=False))
        self.assert_stopped(supervised)
        peer = self.monitor(run_id="run-3")
        self.complete(peer)
        self.complete(autonomous, 2, omit="duty-channel")
        self.assertTrue(autonomous.dispatch_allowed())
        self.now += 2 * SECOND
        self.assert_stopped(autonomous)
        self.assertTrue(peer.dispatch_allowed())

    def test_reject_wrong_binding_channel_or_stale_nonce(self):
        for field in ("run_id", "attempt_id", "source", "nonce", "issued_ns", "channel"):
            with self.subTest(field=field):
                monitor = self.monitor()
                challenge = monitor.issue()[0]
                if field == "channel":
                    accepted = self.answer(monitor, challenge, source="worker")
                else:
                    value = self.now - 1 if field == "issued_ns" else "other"
                    accepted = self.answer(monitor, replace(challenge, **{field: value}))
                self.assertFalse(accepted)
                self.assert_stopped(monitor)
        monitor = self.monitor()
        old = monitor.issue()[0]
        monitor.issue()
        self.assertFalse(self.answer(monitor, old))
        self.assert_stopped(monitor)

    def test_duplicate_reply_and_sequence_gap_stop_healthy_run(self):
        for sequence in (1, 3, True, 2.0):
            with self.subTest(sequence=sequence):
                monitor = self.monitor()
                self.complete(monitor)
                self.assertFalse(self.answer(monitor, monitor.issue()[0], sequence=sequence))
                self.assert_stopped(monitor)
        monitor = self.monitor()
        challenges = monitor.issue()
        for challenge in challenges:
            self.assertTrue(self.answer(monitor, challenge))
        self.assertFalse(self.answer(monitor, challenges[-1]))
        self.assert_stopped(monitor)

    def test_untyped_signals_cannot_satisfy_challenges(self):
        for malformed in (
            {"observed_ns": float(self.now)}, {"healthy": 1},
            {"sequence": True}, {"uncertainty_ns": False}, {"source": None},
        ):
            with self.subTest(malformed=malformed):
                monitor = self.monitor()
                self.assertFalse(self.answer(monitor, monitor.issue()[0], **malformed))
                self.assert_stopped(monitor)

    def test_invalid_observation_interval_and_late_response_fail_closed(self):
        for delay, observation, uncertainty in (
            (SECOND, -1, 0), (SECOND, SECOND + 1, 0), (SECOND, 500, 101),
            (SECOND, 500, -1), (SECOND, 0, 1), (SECOND, SECOND, 1),
            (5 * SECOND, SECOND, 0),
        ):
            with self.subTest(delay=delay, observation=observation, uncertainty=uncertainty):
                monitor = self.monitor()
                challenge = monitor.issue()[0]
                self.now += delay
                self.assertFalse(self.answer(monitor, challenge, uncertainty_ns=uncertainty,
                                             observed_ns=challenge.issued_ns + observation))
                self.assert_stopped(monitor)

    def test_clock_rollback_and_failure_latch_stop(self):
        monitor = self.monitor()
        self.complete(monitor)
        self.now -= 1
        self.assert_stopped(monitor)
        self.now += 1
        self.assert_stopped(monitor)
        timeline = iter([self.now] * (len(MACHINE_SOURCES) + 2))
        monitor = self.monitor(clock=timeline.__next__)
        self.complete(monitor)
        self.assertIsNotNone(monitor.expires_ns)
        self.assert_stopped(monitor)

    def test_late_replies_cannot_restore_a_stopped_or_expired_lease(self):
        for fault in ("disconnect", "expiry"):
            with self.subTest(fault=fault):
                monitor = self.monitor(human_max_age_ns=7 * SECOND)
                self.complete(monitor)
                self.now += 5 * SECOND
                outstanding = monitor.issue()
                if fault == "disconnect":
                    monitor.stop()
                else:
                    self.now += 2 * SECOND
                for challenge in outstanding:
                    self.assertFalse(self.answer(monitor, challenge, sequence=2))
                self.assert_stopped(monitor)
