from dataclasses import replace
from datetime import timedelta

from services.control.policy import COORDINATOR, POLICIES, Denied
from services.gateway.boundary import Boundary, Channel
from tests.fixtures import END, SECURITY, START, Lab, eligible, lease, make_scope


def enrollment(identity, origin="coordinator", purpose="managed-session", peer="host-one"):
    principal = identity.actor.principal if origin == "coordinator" else "service-one"
    return Channel(identity.scope_digest, origin, principal, "process-one", peer, purpose, START, END)


def route(channel):
    protocol, port = ("ssh", 22) if channel.origin == "coordinator" else ("https", 443)
    return dict(peer=channel.peer, purpose=channel.purpose, protocol=protocol, port=port)


class BoundaryTests(Lab):
    def test_coordinator_only_attaches_to_the_enrolled_session(self):
        scope, identity = self.start("S")
        channel = enrollment(identity)
        gate = Boundary(self.ledger, lease(scope), channel)
        approved = route(channel)
        self.assertEqual(gate.check(scope, identity, channel, approved), "managed-session")
        for change in (
            {"purpose": "read-local-marker"}, {"purpose": "tool"}, {"purpose": "model"},
            {"purpose": "shell"}, {"command": "anything"}, {"subsystem": "sftp"},
            {"forward": "peer"}, {"callback": "https://example.invalid"},
            {"peer": "another-host"}, {"protocol": "https"}, {"port": 443}, {"port": 22.0},
        ):
            with self.subTest(change=change), self.assertRaisesRegex(Denied, "route-denied"):
                gate.check(scope, identity, channel, approved | change)

    def test_process_peer_and_scope_must_match_independent_enrollment(self):
        scope, identity = self.start("S")
        channel = enrollment(identity)
        gate = Boundary(self.ledger, lease(scope), channel)
        for change in (
            {"origin": "command"}, {"principal": "different-analyst"}, {"process": "other-client"},
            {"peer": "other-host"}, {"purpose": "supervised-model"}, {"expires": START},
        ):
            with self.subTest(change=change), self.assertRaisesRegex(Denied, "unbound-channel"):
                gate.check(scope, identity, replace(channel, **change), route(channel))

        peer = self.start("S", "peer")
        with self.assertRaisesRegex(Denied, "no-lease"):
            gate.check(*peer, channel, route(channel))
        with self.assertRaisesRegex(Denied, "unbound-channel"):
            Boundary(self.ledger, lease(peer[0]), channel).check(*peer, channel, route(channel))
        wrong_analyst = replace(channel, principal="peer")
        with self.assertRaisesRegex(Denied, "session-denied"):
            Boundary(self.ledger, lease(scope), wrong_analyst).check(
                scope, identity, wrong_analyst, route(wrong_analyst)
            )

    def test_approved_processes_cannot_lend_their_routes_to_workers(self):
        for mode, permitted, forbidden in (
            ("S", [("signed-in-parent", "supervised-model"), ("command", "action-gateway")],
             [("command", "supervised-model"), ("command", "job-poll"), ("command", "target")]),
            ("A", [("orchestrator", "model-broker"), ("worker", "job-poll"),
                   ("worker", "action-gateway")],
             [("worker", "model-broker"), ("worker", "supervised-model"), ("worker", "target"),
              ("worker", "provider"), ("coordinator", "managed-session")]),
        ):
            scope, identity = self.start(mode)
            monitor = lease(scope)
            for origin, purpose in permitted + forbidden:
                with self.subTest(mode=mode, origin=origin, purpose=purpose):
                    channel = enrollment(identity, origin, purpose)
                    gate = Boundary(self.ledger, monitor, channel)
                    if (origin, purpose) in permitted:
                        self.assertEqual(gate.check(scope, identity, channel, route(channel)), purpose)
                    else:
                        with self.assertRaisesRegex(Denied, "origin-denied"):
                            gate.check(scope, identity, channel, route(channel))

    def test_remote_broker_requires_the_exact_authorized_service(self):
        for remote in (False, True):
            scope, identity = self.start("A", remote=remote)
            channel = enrollment(identity, "action-broker", "remote-tool", "staging")
            gate = Boundary(self.ledger, lease(scope), channel)
            if not remote:
                with self.assertRaisesRegex(Denied, "remote-denied"):
                    gate.check(scope, identity, channel, route(channel))
                continue
            self.assertEqual(gate.check(scope, identity, channel, route(channel)), "remote-tool")
            for change in ({"peer": "elsewhere"}, {"redirect": "https://example.invalid"},
                           {"protocol": "http"}, {"port": 8443}, {"payload": "marker"}):
                with self.subTest(change=change), self.assertRaisesRegex(Denied, "route-denied"):
                    gate.check(scope, identity, channel, route(channel) | change)

    def test_health_loss_and_ledger_stop_end_existing_permissions(self):
        for fault in ("supervision", "stop"):
            scope, identity = self.start("S")
            channel = enrollment(identity)
            monitor = lease(scope)
            gate = Boundary(self.ledger, monitor, channel)
            self.assertEqual(gate.check(scope, identity, channel, route(channel)), "managed-session")
            if fault == "supervision":
                monitor.stop()
            else:
                self.connect().stop(SECURITY, scope["attempt"])
            with self.assertRaisesRegex(Denied, "no-lease" if fault == "supervision" else "inactive"):
                gate.check(scope, identity, channel, route(channel))

    def test_connection_expiry_is_independent_of_attempt_lifetime(self):
        scope = make_scope(self.policy, "S")
        scope["expires"] = self.policy.organization["S"]["expires"] = "2026-12-24T02:00:00Z"
        scope["limits"]["seconds"] = 7200
        identity = eligible(scope)
        self.ledger.reserve(scope, identity)
        self.ledger.activate(scope, identity, inventory_receipt="independent")
        monitor = lease(scope)
        channel = enrollment(identity)
        oversized = replace(channel, expires="2026-12-24T01:00:01Z")
        with self.assertRaisesRegex(Denied, "session-denied"):
            Boundary(self.ledger, monitor, oversized).check(scope, identity, oversized, route(oversized))
        self.now += timedelta(minutes=10)
        with self.assertRaisesRegex(Denied, "channel-window"):
            Boundary(self.ledger, monitor, channel).check(scope, identity, channel, route(channel))

    def test_profiles_ship_closed_without_alternate_ssh_access(self):
        self.assertEqual(COORDINATOR["default"], "deny")
        self.assertEqual(COORDINATOR["cache"], "per-attempt")
        self.assertEqual(COORDINATOR["history"], "per-attempt")
        config = POLICIES.parent / "images" / "agent" / "sshd_config"
        directives = {}
        for line in config.read_text().splitlines():
            if line.strip() and not line.startswith("#"):
                key, value = line.split(maxsplit=1)
                self.assertNotIn(key.lower(), directives)
                directives[key.lower()] = value
        self.assertFalse({"include", "match", "subsystem", "acceptenv"} & directives.keys())
        for key in ("permitrootlogin", "passwordauthentication", "kbdinteractiveauthentication",
                    "permittty", "permituserrc", "permituserenvironment", "permittunnel",
                    "allowtcpforwarding", "allowagentforwarding", "x11forwarding",
                    "allowstreamlocalforwarding"):
            self.assertEqual(directives[key], "no", key)
        self.assertEqual(directives["listenaddress"], "127.0.0.1")
        self.assertEqual(directives["denyusers"], "*")
        self.assertEqual(directives["disableforwarding"], "yes")
        self.assertEqual(directives["authenticationmethods"], "publickey")
        self.assertEqual(directives["authorizedkeysfile"], "none")
        self.assertEqual(directives["forcecommand"], "/usr/local/libexec/daybreak-session")
