"""Export forecast tables, visualization and a concise analytical summary."""

from __future__ import annotations

from pathlib import Path

import matplotlib.pyplot as plt
import pandas as pd

from .forecasting import ForecastResult


def export_outputs(data: pd.DataFrame, result: ForecastResult, output_dir: Path) -> None:
    output_dir.mkdir(parents=True, exist_ok=True)
    result.metrics.to_csv(output_dir / "forecast_metrics.csv", index=False)
    result.holdout_predictions.to_csv(output_dir / "holdout_predictions.csv", index=False)
    result.future_forecast.to_csv(output_dir / "monthly_revenue_forecast.csv", index=False)

    figure, axis = plt.subplots(figsize=(11, 5.5))
    axis.plot(data["month_start"], data["net_revenue"], marker="o", label="Actual revenue")
    forecast = result.future_forecast
    axis.plot(
        forecast["month_start"],
        forecast["forecast_revenue"],
        marker="o",
        linestyle="--",
        label=f"Forecast ({result.selected_model})",
    )
    axis.fill_between(
        forecast["month_start"],
        forecast["uncertainty_low"],
        forecast["uncertainty_high"],
        alpha=0.18,
        label="Heuristic uncertainty band",
    )
    axis.set_title("BikeStores Monthly Net Revenue Forecast")
    axis.set_xlabel("Month")
    axis.set_ylabel("Net Revenue (USD)")
    axis.grid(alpha=0.25)
    axis.legend()
    figure.tight_layout()
    figure.savefig(output_dir / "monthly_revenue_forecast.png", dpi=160)
    plt.close(figure)

    best = result.metrics.iloc[0]
    total_forecast = result.future_forecast["forecast_revenue"].sum()
    summary = f"""# Advanced Analytics Summary

## Selected model

`{result.selected_model}` achieved the lowest holdout MAE among four transparent
baseline models.

| Metric | Holdout result |
|---|---:|
| MAE | ${best['mae']:,.2f} |
| RMSE | ${best['rmse']:,.2f} |
| MAPE | {best['mape_pct']:.2f}% |

## Forward estimate

The next {len(result.future_forecast)} months have a combined point forecast of
${total_forecast:,.2f}. The uncertainty band is a heuristic based on holdout RMSE,
not a calibrated probabilistic confidence interval.

## Decision use

- Use the forecast as a directional planning baseline, not an automated target.
- Refit after each new monthly load and compare model error over time.
- Do not use the current sample for long-horizon budgeting: it contains only
  {len(data)} monthly observations.
"""
    (output_dir / "advanced_analytics_summary.md").write_text(summary, encoding="utf-8")
