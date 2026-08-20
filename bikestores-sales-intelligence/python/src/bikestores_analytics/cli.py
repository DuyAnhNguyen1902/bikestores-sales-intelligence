"""Command-line entry point for BikeStores monthly revenue forecasting."""

from __future__ import annotations

import argparse
from pathlib import Path

from .config import DatabaseConfig
from .data import load_sample_csv, load_sqlserver
from .forecasting import run_forecast
from .reporting import export_outputs


def build_parser() -> argparse.ArgumentParser:
    project_root = Path(__file__).resolve().parents[3]
    parser = argparse.ArgumentParser(description="Run BikeStores revenue forecasting.")
    parser.add_argument("--source", choices=["sample", "sqlserver"], default="sample")
    parser.add_argument(
        "--input",
        type=Path,
        default=project_root / "python" / "data" / "sample_monthly_revenue.csv",
    )
    parser.add_argument(
        "--query",
        type=Path,
        default=project_root / "python" / "sql" / "monthly_revenue.sql",
    )
    parser.add_argument(
        "--output-dir", type=Path, default=project_root / "python" / "outputs"
    )
    parser.add_argument("--forecast-horizon", type=int, default=3)
    parser.add_argument("--holdout-months", type=int, default=6)
    return parser


def main() -> None:
    args = build_parser().parse_args()
    if args.source == "sample":
        data = load_sample_csv(args.input)
    else:
        data = load_sqlserver(DatabaseConfig.from_env(), args.query)

    result = run_forecast(data, horizon=args.forecast_horizon, holdout=args.holdout_months)
    export_outputs(data, result, args.output_dir)
    print(f"Selected model: {result.selected_model}")
    print(result.metrics.to_string(index=False))
    print(f"Outputs written to: {args.output_dir.resolve()}")


if __name__ == "__main__":
    main()
