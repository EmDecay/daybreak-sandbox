from pathlib import Path
import tomllib
import unittest


class Profile(unittest.TestCase):
    def test_managed_profile(self):
        profile = Path(__file__).resolve().parents[2] / "images/agent/codex"
        defaults = tomllib.loads((profile / "config.toml").read_text())
        rules = tomllib.loads((profile / "requirements.toml").read_text())
        self.assertTrue(rules["network_proxy"]["enabled"] and defaults["features"]["network_proxy"])
        self.assertEqual(rules["allowed_permission_profiles"], {defaults["default_permissions"]: True})
        active = rules["permissions"][defaults["default_permissions"]]
        self.assertFalse(active["network"]["enabled"])
        self.assertEqual(active["filesystem"]["/srv/fixture"], "read")
        self.assertEqual(active["filesystem"]["/run/daybreak"], "deny")
        self.assertNotIn("sandbox_mode", defaults)
        self.assertEqual(rules["allowed_approval_policies"], ["on-request"])
        self.assertEqual(rules["allowed_approvals_reviewers"], ["auto_review"])
