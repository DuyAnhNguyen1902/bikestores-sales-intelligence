from pathlib import Path
import sys
import unittest

PROJECT_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(PROJECT_ROOT / "python" / "src"))

from bikestores_analytics.data import load_sample_csv
from bikestores_analytics.forecasting import run_forecast


class ForecastingTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.data = load_sample_csv(
            PROJECT_ROOT / "python" / "data" / "sample_monthly_revenue.csv"
        )

    def test_forecast_returns_ranked_metrics_and_future_months(self) -> None:
        result = run_forecast(self.data, horizon=3, holdout=6)
        self.assertEqual(len(result.metrics), 4)
        self.assertEqual(len(result.future_forecast), 3)
        self.assertTrue((result.future_forecast["forecast_revenue"] >= 0).all())
        self.assertEqual(str(result.future_forecast.iloc[0]["month_start"].date()), "2018-04-01")

    def test_short_history_is_rejected(self) -> None:
        with self.assertRaisesRegex(ValueError, "At least"):
            run_forecast(self.data.head(10), horizon=3, holdout=6)


if __name__ == "__main__":
    unittest.main()
