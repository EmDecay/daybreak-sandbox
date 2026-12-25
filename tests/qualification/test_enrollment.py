from dataclasses import replace

from services.control.enrollment import Host, accept, challenge
from services.control.policy import Denied
from tests.fixtures import END, Lab


class Enrollment(Lab):
    def test_substitution_and_replay(self):
        run = self.start("S", activate=False)
        host = Host(run[0]["attempt"], "i-"+"1"*17, "worker", run[0]["image"], "b"*64)
        nonce = challenge(self.ledger, *run, host, END)

        def enroll(observed, disabled=True):
            return accept(self.ledger, *run, observed, nonce,
                          receipt="attestation", metadata_disabled=disabled)

        with self.assertRaisesRegex(Denied, "invalid-attestation"):
            enroll(host, False)
        for change in (dict(instance="i-"+"2"*17), dict(image="c"*64),
                       dict(public_key_digest="d"*64), dict(role="target")):
            with self.assertRaisesRegex(Denied, "stale-or-mismatched-host"):
                enroll(replace(host, **change))
        self.assertEqual(enroll(host), host)
        with self.assertRaisesRegex(Denied, "stale-or-mismatched-host"):
            enroll(host)
