"""Offline channel policy for trusted gateways and session supervisors.

The provisioner supplies an enrolled binding. The organization's transport
verifier independently supplies authenticated claims for the connected peer
and process. Neither source may come from the worker's request. This decision
opens no connection and does not replace broker or receiver authorization.
"""

from dataclasses import dataclass

from services.control.policy import COORDINATOR, reference, require, utc


@dataclass(frozen=True)
class Channel:
    scope_digest: str
    origin: str
    principal: str
    process: str
    peer: str
    purpose: str
    issued: str
    expires: str


# These are logical services behind per-attempt endpoint bindings, never URLs.
_ROUTES = {
    "S": {
        "coordinator": {"managed-session"},
        "signed-in-parent": {"supervised-model"},
        "command": {"action-gateway"},
        "action-broker": {"remote-tool"},
    },
    "A": {
        "worker": {"job-poll", "action-gateway"},
        "orchestrator": {"model-broker"},
        "action-broker": {"remote-tool"},
    },
}


class Boundary:
    def __init__(self, ledger, monitor, enrolled: Channel):
        self.ledger, self.monitor, self.enrolled = ledger, monitor, enrolled

    def check(self, scope, identity, authenticated: Channel, request: dict) -> str:
        """Recheck on connection, before dispatch and throughout an open stream."""
        with self.ledger.transaction():
            self.ledger._current(scope, identity, "active")
            require(self.monitor.covers(scope) and self.monitor.dispatch_allowed(), "no-lease")
            channel = authenticated
            require(type(channel) is Channel and channel == self.enrolled
                    and channel.scope_digest == identity.scope_digest
                    and all(reference(value) for value in (
                        channel.origin, channel.principal, channel.process, channel.peer, channel.purpose
                    )), "unbound-channel")
            issued, expires = utc(channel.issued), utc(channel.expires)
            require(utc(scope["start"]) <= issued <= self.ledger.clock() < expires <= utc(scope["expires"]),
                    "channel-window")
            routes = _ROUTES.get(scope["mode"], {})
            require(channel.purpose in routes.get(channel.origin, ()), "origin-denied")
            if channel.origin == "coordinator":
                require(channel.principal == scope["operator"]
                        and (expires - issued).total_seconds() <= COORDINATOR["max_seconds"],
                        "session-denied")
                transport = COORDINATOR["transport"]
            else:
                if channel.purpose == "remote-tool":
                    require(channel.peer == scope.get("remote"), "remote-denied")
                transport = {"purpose": channel.purpose, "protocol": "https", "port": 443}

            # Exact shape also excludes URL overrides, forwarding, redirects,
            # shell commands, subsystems and arbitrary payload relays.
            require(type(request) is dict and type(request.get("port")) is int
                    and request == {**transport, "peer": channel.peer}, "route-denied")
            return channel.purpose
