"""Load and validate monthly BikeStores revenue from CSV or SQL Server."""

from __future__ import annotations

from pathlib import Path

import pandas as pd

from .config import DatabaseConfig

REQUIRED_COLUMNS = {"month_start", "net_revenue"}


def validate_monthly_data(frame: pd.DataFrame) -> pd.DataFrame:
    missing = REQUIRED_COLUMNS.difference(frame.columns)
    if missing:
        raise ValueError(f"Monthly dataset is missing columns: {sorted(missing)}")

    data = frame.loc[:, ["month_start", "net_revenue"]].copy()
    data["month_start"] = pd.to_datetime(data["month_start"], errors="raise")
    data["month_start"] = data["month_start"].dt.to_period("M").dt.to_timestamp()
    data["net_revenue"] = pd.to_numeric(data["net_revenue"], errors="raise")
    data = data.sort_values("month_start", ignore_index=True)

    if data.empty:
        raise ValueError("Monthly dataset is empty.")
    if data["month_start"].duplicated().any():
        raise ValueError("month_start must be unique at monthly grain.")
    if data["net_revenue"].isna().any() or (data["net_revenue"] < 0).any():
        raise ValueError("net_revenue must be non-null and non-negative.")

    expected = pd.date_range(data["month_start"].min(), data["month_start"].max(), freq="MS")
    if len(expected) != len(data) or not data["month_start"].equals(pd.Series(expected)):
        raise ValueError("Monthly data must be continuous with one row per calendar month.")

    return data


def load_sample_csv(path: Path) -> pd.DataFrame:
    return validate_monthly_data(pd.read_csv(path))


def load_sqlserver(config: DatabaseConfig, query_path: Path) -> pd.DataFrame:
    try:
        from sqlalchemy import create_engine
    except ImportError as exc:
        raise RuntimeError("Install SQLAlchemy and pyodbc for SQL Server mode.") from exc

    query = query_path.read_text(encoding="utf-8")
    engine = create_engine(config.sqlalchemy_url(), pool_pre_ping=True)
    try:
        with engine.connect() as connection:
            frame = pd.read_sql_query(query, connection)
    finally:
        engine.dispose()
    return validate_monthly_data(frame)
