"""Backtested monthly revenue forecasting with transparent baseline models."""

from __future__ import annotations

from dataclasses import dataclass

import numpy as np
import pandas as pd
from sklearn.linear_model import LinearRegression
from sklearn.metrics import mean_absolute_error, mean_squared_error


@dataclass(frozen=True)
class ForecastResult:
    selected_model: str
    metrics: pd.DataFrame
    holdout_predictions: pd.DataFrame
    future_forecast: pd.DataFrame


def _mape(actual: np.ndarray, predicted: np.ndarray) -> float:
    denominator = np.where(actual == 0, np.nan, np.abs(actual))
    return float(np.nanmean(np.abs(actual - predicted) / denominator) * 100)


def _features(dates: pd.Series, origin: pd.Timestamp) -> np.ndarray:
    month_index = (
        (dates.dt.year - origin.year) * 12 + (dates.dt.month - origin.month)
    ).to_numpy(dtype=float)
    angle = 2 * np.pi * (dates.dt.month.to_numpy(dtype=float) - 1) / 12
    return np.column_stack([month_index, np.sin(angle), np.cos(angle)])


def _seasonal_naive(history: np.ndarray, horizon: int) -> np.ndarray:
    values = list(history.astype(float))
    predictions: list[float] = []
    for _ in range(horizon):
        prediction = values[-12] if len(values) >= 12 else values[-1]
        predictions.append(prediction)
        values.append(prediction)
    return np.asarray(predictions)


def _predict_model(
    model_name: str,
    train_dates: pd.Series,
    train_values: np.ndarray,
    target_dates: pd.Series,
) -> np.ndarray:
    horizon = len(target_dates)
    if model_name == "naive_last_value":
        return np.repeat(train_values[-1], horizon)
    if model_name == "moving_average_3":
        return np.repeat(np.mean(train_values[-3:]), horizon)
    if model_name == "seasonal_naive_12":
        return _seasonal_naive(train_values, horizon)
    if model_name == "seasonal_trend_regression":
        origin = train_dates.iloc[0]
        model = LinearRegression()
        model.fit(_features(train_dates, origin), train_values)
        return model.predict(_features(target_dates, origin))
    raise ValueError(f"Unsupported model: {model_name}")


def run_forecast(data: pd.DataFrame, horizon: int = 3, holdout: int = 6) -> ForecastResult:
    if horizon < 1:
        raise ValueError("horizon must be at least 1.")
    if holdout < 3:
        raise ValueError("holdout must be at least 3 months.")
    if len(data) < holdout + 12:
        raise ValueError("At least holdout + 12 monthly observations are required.")

    train = data.iloc[:-holdout].reset_index(drop=True)
    test = data.iloc[-holdout:].reset_index(drop=True)
    train_values = train["net_revenue"].to_numpy(dtype=float)
    actual = test["net_revenue"].to_numpy(dtype=float)
    model_names = [
        "naive_last_value",
        "moving_average_3",
        "seasonal_naive_12",
        "seasonal_trend_regression",
    ]

    metric_rows: list[dict[str, float | str]] = []
    prediction_map: dict[str, np.ndarray] = {}
    for model_name in model_names:
        predicted = np.maximum(
            _predict_model(model_name, train["month_start"], train_values, test["month_start"]),
            0,
        )
        prediction_map[model_name] = predicted
        metric_rows.append(
            {
                "model": model_name,
                "mae": float(mean_absolute_error(actual, predicted)),
                "rmse": float(np.sqrt(mean_squared_error(actual, predicted))),
                "mape_pct": _mape(actual, predicted),
            }
        )

    metrics = pd.DataFrame(metric_rows).sort_values(["mae", "rmse"], ignore_index=True)
    selected_model = str(metrics.iloc[0]["model"])
    selected_holdout = prediction_map[selected_model]
    holdout_predictions = test.assign(predicted_revenue=selected_holdout)
    holdout_predictions["absolute_error"] = np.abs(
        holdout_predictions["net_revenue"] - holdout_predictions["predicted_revenue"]
    )

    future_dates = pd.Series(
        pd.date_range(data["month_start"].iloc[-1] + pd.offsets.MonthBegin(1), periods=horizon, freq="MS")
    )
    future_values = np.maximum(
        _predict_model(
            selected_model,
            data["month_start"],
            data["net_revenue"].to_numpy(dtype=float),
            future_dates,
        ),
        0,
    )
    selected_rmse = float(metrics.loc[metrics["model"] == selected_model, "rmse"].iloc[0])
    future_forecast = pd.DataFrame(
        {
            "month_start": future_dates,
            "forecast_revenue": future_values,
            "uncertainty_low": np.maximum(future_values - 1.96 * selected_rmse, 0),
            "uncertainty_high": future_values + 1.96 * selected_rmse,
            "model": selected_model,
        }
    )

    return ForecastResult(selected_model, metrics, holdout_predictions, future_forecast)
