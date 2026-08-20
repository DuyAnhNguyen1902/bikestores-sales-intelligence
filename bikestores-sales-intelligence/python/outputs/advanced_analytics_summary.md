# Advanced Analytics Summary

## Selected model

`seasonal_trend_regression` achieved the lowest holdout MAE among four transparent
baseline models.

| Metric | Holdout result |
|---|---:|
| MAE | $52,026.53 |
| RMSE | $66,496.39 |
| MAPE | 21.07% |

## Forward estimate

The next 3 months have a combined point forecast of
$1,012,908.85. The uncertainty band is a heuristic based on holdout RMSE,
not a calibrated probabilistic confidence interval.

## Decision use

- Use the forecast as a directional planning baseline, not an automated target.
- Refit after each new monthly load and compare model error over time.
- Do not use the current sample for long-horizon budgeting: it contains only
  27 monthly observations.
