import csv
from pathlib import Path
import unittest


class Coverage(unittest.TestCase):
    def test_all_controls_and_review_cases_have_owners_and_receipts(self):
        root = Path(__file__).resolve().parents[1]
        with (root / "coverage.csv").open() as stream:
            rows = list(csv.DictReader(stream))
        expected = [f"{kind}{i:02}" for kind, n in dict(V=16, R=15, L=16, C=4).items()
                    for i in range(1, n+1)] + [f"Review {i}" for i in range(1, 16)]
        self.assertCountEqual([row["case"] for row in rows], expected)
        for row in rows:
            with self.subTest(case=row["case"]):
                for key, value in row.items():
                    if key != "partial_offline_checks":
                        self.assertTrue(value, key)
                contract, section = row["contract"].split("#")
                text = (root / contract).read_text()
                if row["case"].startswith("Review "):
                    self.assertIn("**" + row["case"].split()[1] + " ·", text)
                else:
                    self.assertIn("| " + section + " |", text)
                for check in row["partial_offline_checks"].split():
                    path, _, name = check.partition("::")
                    self.assertIn(name, (root / path).read_text())
