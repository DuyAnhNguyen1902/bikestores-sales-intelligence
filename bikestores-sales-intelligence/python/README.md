# Advanced Analytics Module

This module adds a reproducible, introductory ML extension to the governed SQL
Server warehouse. It forecasts monthly completed-order Net Revenue.

The versioned sample CSV contains monthly values rounded to two decimals, so its
sum is $6,662,615.25 versus the four-decimal warehouse total of $6,662,615.2441.
This $0.01 display-rounding difference is documented and is not a pipeline error.

## Models compared

- Last-value naive baseline
- Three-month moving average
- Twelve-month seasonal naive
- Linear regression with trend and cyclical month features

The final model is selected by lowest MAE on the last six observed months. This
is intentionally transparent because the sample has only 27 months of data.

## Local demo

```bash
python -m venv .venv
# Windows: .venv\Scripts\activate
pip install -r requirements.txt
pip install -e .
python -m bikestores_analytics.cli --source sample
```

## SQL Server mode

Copy `.env.example` to `.env`, configure the values in your terminal environment
and run:

```bash
python -m bikestores_analytics.cli --source sqlserver
```

The package never stores a real password in source control. SQL Server mode
requires Microsoft ODBC Driver 18.

## Outputs

- `forecast_metrics.csv`
- `holdout_predictions.csv`
- `monthly_revenue_forecast.csv`
- `monthly_revenue_forecast.png`
- `advanced_analytics_summary.md`

The uncertainty band is a holdout-RMSE heuristic and must not be described as a
calibrated statistical confidence interval.
