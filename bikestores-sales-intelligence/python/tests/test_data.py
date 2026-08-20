from pathlib import Path
import sys
import unittest

import pandas as pd

PROJECT_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(PROJECT_ROOT / "python" / "src"))

from bikestores_analytics.data import load_sample_csv, validate_monthly_data


class MonthlyDataTests(unittest.TestCase):
    def test_sample_is_continuous_and_matches_reconciled_revenue(self) -> None:
        data = load_sample_csv(PROJECT_ROOT / "python" / "data" / "sample_monthly_revenue.csv")
        self.assertEqual(len(data), 27)
        # The versioned demo CSV contains monthly values rounded to cents.
        self.assertAlmostEqual(data["net_revenue"].sum(), 6_662_615.25, places=2)

    def test_duplicate_month_is_rejected(self) -> None:
        frame = pd.DataFrame(
            {"month_start": ["2018-01-01", "2018-01-01"], "net_revenue": [1, 2]}
        )
        with self.assertRaisesRegex(ValueError, "unique"):
            validate_monthly_data(frame)


if __name__ == "__main__":
    unittest.main()
