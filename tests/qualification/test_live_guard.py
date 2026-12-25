from dataclasses import replace
from datetime import UTC, datetime, timedelta
from pathlib import Path
from uuid import uuid4

from services.control.policy import Denied
from tests.fixtures import Lab
from tests.live import Permit, qualify


class LiveGuard(Lab):
    def test_reject_before_contacting_any_adapter(self):
        permit = Permit("123456789012", "us-west-2", "dedicated", "S", uuid4(), uuid4(),
                        "approval", "0"*64, datetime.now(UTC) + timedelta(minutes=1), 100)
        self.assertEqual(permit.state_key, f"runs/{permit.run}/{permit.attempt}/terraform.tfstate")
        for diff in (dict(account=""), dict(region="default"), dict(role=""),
                     dict(approval="<unset>"), dict(mode="H"), dict(cost_micros=0),
                     dict(attempt=permit.run)):
            with self.assertRaisesRegex(Denied, "invalid-permit"):
                qualify(replace(permit, **diff), Path(__file__), None, None)
        with self.assertRaisesRegex(Denied, "plan-changed"):
            qualify(permit, Path(__file__), None, None)
