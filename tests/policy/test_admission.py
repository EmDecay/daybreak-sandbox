import json
from dataclasses import replace
from datetime import timedelta

from services.control.policy import (
    Denied, POLICIES, Policy, RULES, SCHEMA, VALIDATOR, check_profile, utc,
)
from tests.fixtures import END, Lab, eligible, make_scope, organization


class Admission(Lab):
    def test_closed_by_default_and_independent(self):
        VALIDATOR.check_schema(SCHEMA)
        example = json.loads((POLICIES / "organization.example.json").read_text())
        for mode in "HSA":
            scope = make_scope(self.policy, mode)
            identity = eligible(scope)
            with self.assertRaisesRegex(Denied, "mode-closed"):
                Policy(organization()).admit(scope, identity, self.now)
            with self.assertRaises(Denied):
                check_profile(example, mode, self.now)
            isolated = Policy(organization(), {mode: True})
            self.assertEqual(isolated.admit(scope, identity, self.now), identity.scope_digest)
            for peer in set("HSA") - {mode}:
                other = make_scope(self.policy, peer)
                with self.assertRaisesRegex(Denied, "mode-closed"):
                    isolated.admit(other, eligible(other), self.now)
            other_modes = frozenset("SA" if mode == "H" else "H")
            with self.assertRaisesRegex(Denied, "ineligible-operator"):
                self.policy.admit(scope, replace(identity, modes=other_modes), self.now)

    def test_missing_personal_grant(self):
        scope = make_scope(self.policy, "H")
        identity = eligible(scope)
        del identity.receipts["personal-github"]
        with self.assertRaisesRegex(Denied, "missing:personal-github"):
            self.policy.admit(scope, identity, self.now)

    def test_each_required_receipt_absent_or_expired(self):
        for mode in "HSA":
            scope = make_scope(self.policy, mode)
            if mode == "H":
                scope["scan"]["restricted"] = True
            else:
                scope["remote"] = "staging"
            identity = eligible(scope)
            self.assertTrue(set(RULES["red"]) <= identity.receipts.keys())
            for name in identity.receipts:
                with self.subTest(mode=mode, missing=name):
                    broken = eligible(scope)
                    del broken.receipts[name]
                    for expired in (False, True):
                        if expired:
                            broken.receipts[name] = ("proof", scope["start"])
                        with self.assertRaisesRegex(Denied, "missing:" + name):
                            self.policy.admit(scope, broken, self.now)

    def test_strict_scope(self):
        scope = make_scope(self.policy, "A")
        for key in tuple(scope):
            bad = scope.copy()
            del bad[key]
            self.assertFalse(VALIDATOR.is_valid(bad), key)
        for key in scope["limits"]:
            for value in (0, -1, False, None):
                self.assertFalse(VALIDATOR.is_valid(scope | {"limits": scope["limits"] | {key: value}}))
        for diff in (dict(data=["customer"]), dict(workspace="team"), dict(run="bad"),
                     dict(expires="2026-12-25"), dict(authorization="<pending>"),
                     dict(operator=""), dict(actions=[]), dict(enabled=True)):
            self.assertFalse(VALIDATOR.is_valid(scope | diff))
        hosted = make_scope(self.policy, "H")
        hosted["scan"]["paths"] = ["../other"]
        self.assertFalse(VALIDATOR.is_valid(hosted))

    def test_mismatched_binding(self):
        scope = make_scope(self.policy, "A")
        for diff in (dict(project="sibling"), dict(program="daybreak_blue"), dict(model="other")):
            changed = scope | diff
            with self.assertRaisesRegex(Denied, "profile-mismatch"):
                self.policy.admit(changed, eligible(changed), self.now)
        for diff in (dict(target="other"), dict(operator="someone"), dict(policy="f"*64)):
            with self.assertRaises(Denied):
                self.policy.admit(scope | diff, eligible(scope), self.now)
        for diff in (dict(project="default"), dict(program="daybreak_blue"),
                     dict(model="gpt-5.5-cyber-preview")):
            org = organization()
            org["A"].update(diff)
            with self.assertRaises(Denied):
                check_profile(org, "A", self.now)

    def test_windows(self):
        scope = make_scope(self.policy, "S")
        identity = eligible(scope)
        for when in (self.now - timedelta(seconds=1), utc(END)):
            with self.assertRaises(Denied):
                self.policy.admit(scope, identity, when)
        self.policy.admit(scope, identity, utc(END) - timedelta(seconds=1))
        scope["limits"]["seconds"] -= 1
        with self.assertRaisesRegex(Denied, "duration"):
            self.policy.admit(scope, eligible(scope), self.now)

    def test_stricter_lab_controls_survive_vendor_cutoffs(self):
        for day, mode, controls in (
            ("2026-12-14", "S", ["strong-auth"]),
            ("2027-01-30", "A", ["broker-wif", "source-ip"]),
            ("2027-02-01", "A", ["model-access"])
        ):
            for offset in (-1, 0, 1):
                when = utc(day+"T00:00:00Z") + timedelta(days=offset)
                expiry = (when + timedelta(minutes=10)).strftime("%Y-%m-%dT%H:%M:%SZ")
                scope = make_scope(self.policy, mode)
                scope.update(start=when.strftime("%Y-%m-%dT%H:%M:%SZ"), expires=expiry)
                self.policy.organization[mode]["expires"] = expiry
                self.policy.admit(scope, eligible(scope), when)
                for control in controls:
                    broken = eligible(scope)
                    del broken.receipts[control]
                    with self.assertRaisesRegex(Denied, "missing:"+control):
                        self.policy.admit(scope, broken, when)
