import json
from pathlib import Path
from uuid import uuid4

from services.control.ledger import CLEANUP
from services.control.policy import Denied
from services.evidence.records import append, verify_purge
from tests.fixtures import Lab, POOLS, SECURITY, eligible, make_scope
from tests.routine import check_plan, preflight


class Qualification(Lab):
    def test_no_apply(self):
        for text in ('', 'run "x" {}', 'run "x" { command=apply }',
                     'run "x" { # command = plan\n }',
                     'run "x" {command=plan}\nrun "y" {command=apply}'):
            with self.assertRaisesRegex(ValueError, "explicit command"):
                check_plan(text)
        with self.assertRaisesRegex(ValueError, "offline AWS"):
            check_plan('run "x" { command=plan }')
        directory = Path(self.path).parent
        with self.assertRaisesRegex(ValueError, "missing or unexpected"):
            preflight(directory, {})
        (directory / "rogue.tftest.hcl").write_text('run "x" {}')
        with self.assertRaisesRegex(ValueError, "rogue"):
            preflight(directory, {})

    def test_freeze_during_provisioning(self):
        active = self.start("S")
        pending = self.start("A", activate=False)
        with self.assertRaisesRegex(Denied, "missing-inventory"):
            self.ledger.activate(*pending, inventory_receipt=None)
        self.ledger.freeze(SECURITY)
        other = self.connect()
        fresh = make_scope(self.policy, "S")
        with self.assertRaisesRegex(Denied, "frozen"):
            other.reserve(fresh, eligible(fresh))
        other.reopen(SECURITY, "reconciled")
        with self.assertRaisesRegex(Denied, "inactive"):
            other.activate(*pending, inventory_receipt="late")
        self.assertFalse(other.revalidate(*active))
        self.assertFalse(other.revalidate(*pending))

    def test_slots_survive_restart(self):
        x = self.start("A")
        y = self.start("S", "peer")
        attempt = x[0]["attempt"]
        with self.assertRaisesRegex(Denied, "role-denied"):
            self.ledger.stop(y[1].actor, attempt)
        self.ledger.stop(x[1].actor, attempt)
        other = self.connect()
        z = make_scope(self.policy, "S")
        with self.assertRaisesRegex(Denied, "capacity"):
            other.reserve(z, eligible(z))
        proofs = dict.fromkeys(CLEANUP, "verified")
        for missing in CLEANUP:
            with self.assertRaisesRegex(Denied, "unproven-cleanup"):
                other.close(SECURITY, attempt, proofs | {missing: None})
        self.assertEqual(other._get(attempt)["cidr"], POOLS[0])
        other.close(SECURITY, attempt, proofs)
        self.assertEqual(other.reserve(z, eligible(z)), POOLS[0])
        self.assertFalse(other.revalidate(*x))
        self.assertTrue(other.revalidate(*y))

    def test_capacity_extension(self):
        peer = self.start("S")
        self.start("A", "second")
        self.ledger = self.connect((*POOLS, "10.2.2.0/24"))
        third = self.start("S", "third")
        self.assertTrue(self.ledger.revalidate(*peer))
        self.assertEqual(self.ledger._get(third[0]["attempt"])["cidr"], "10.2.2.0/24")

    def test_redaction(self):
        path = Path(self.path).with_suffix(".jsonl")
        scope = make_scope(self.policy, "A") | {"prompt": "canary", "token": "canary"}
        for event in ("denied", "quarantined"):
            append(path, scope, event, uuid4().hex)
        records = path.read_text()
        self.assertNotIn("canary", records)
        self.assertNotIn(scope["operator"], records)
        self.assertEqual([json.loads(line)["event"] for line in records.splitlines()],
                         ["denied", "quarantined"])

    def test_purge_requires_all_versions(self):
        expired = {("fixture", "v1"), ("fixture", "v2")}
        held = {("fixture", "held")}
        marker = {("fixture", "delete-marker")}
        before = expired | held | marker
        for after in (marker, before, marker | held | {("fixture", "v1")}):
            with self.assertRaises(Denied):
                verify_purge(before, after, expired, held, complete=True)
        with self.assertRaises(Denied):
            verify_purge(before, marker | held, expired, held, complete=False)
        verify_purge(before, marker | held, expired, held, complete=True)
