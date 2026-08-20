# BikeStores Sales Intelligence Platform

End-to-end analytics engineering portfolio project built from the Microsoft SQL
Server BikeStores sample database. It covers source profiling, transactional
staging, dimensional modelling, analytical marts, persistent Data Quality,
master orchestration, Power BI and backtested Python forecasting.

## Project outcomes

| Area                           |                                        Validated result |
| ------------------------------ | ------------------------------------------------------: |
| Source entities profiled       |                                                9 tables |
| Staging load                   |                                              9,071 rows |
| Master pipeline                |                                    4/4 steps successful |
| Master business rows processed |                                                  21,969 |
| Data Quality                   |                             34 checks; 0 ERROR failures |
| Revenue reconciliation         |                      $6,662,615.2441; difference 0.0000 |
| Power BI                       | 49 production measures; 3 analytical pages + Guide + QA |
| Forecasting                    |                4 models compared; 4/4 unit tests passed |

## Business objective

Provide governed decision support for:

- Revenue, completed orders, customers and time trends
- Product, category and brand contribution
- Store and staff productivity
- Latest-snapshot inventory risk
- Directional monthly revenue planning

Official revenue includes completed orders only (`order_status = 4`). Profit is
out of scope because BikeStores does not provide product cost or COGS.

## Architecture

```mermaid
flowchart LR
    A[(BikeStores OLTP)] -->|Full batch extraction| B[stg schema]
    B --> C[dw star schema]
    C --> D[mart schema]
    D --> E[Power BI]
    C --> F[Python forecasting]
    B --> G[Data Quality gate]
    C --> G
    D --> G
    H[Master procedure] --> B
    H --> C
    H --> D
    H --> G
    H --> I[(metadata audit)]
    J[SQL Server Agent scripts] -. optional schedule .-> H
```

The OLTP source remains read-only. All analytical objects live in a separate
`BikeStoresDW` database with `stg`, `dw`, `mart` and `metadata` schemas.

## Repository structure

```text
.
|-- sql/
|   |-- 01_profiling/       Source discovery and baseline reconciliation
|   |-- 02_staging/         Transactional full-refresh staging
|   |-- 03_warehouse/       Dimensions and sales/inventory facts
|   |-- 04_data_marts/      Monthly, RFM and latest inventory marts
|   |-- 05_quality/         Persistent 34-check quality framework
|   |-- 06_orchestration/   Fail-fast master pipeline and step audit
|   `-- 07_scheduling/      SQL Server Agent creation and safe activation
|-- powerbi/                Semantic model, 49 DAX measures and page spec
|-- python/                 Forecasting package, tests, data and outputs
|-- docs/                   Requirements, models, insights and case study
|-- deploy_core.sql         SQLCMD deployment entry point
|-- PROJECT_RUNBOOK.md      Complete execution order
`-- .github/workflows/      Python CI
```

## Data model

Sales fact grain: one row per `order_id + item_id`.

Inventory fact grain: one row per `snapshot_date + store + product`.

Core dimensions:

- `dw.dim_date`
- `dw.dim_customer`
- `dw.dim_product`
- `dw.dim_store`
- `dw.dim_staff`

See [dimensional model](docs/dimensional_model.md) and
[data mart design](docs/data_mart_design.md).

## Quick start — SQL Server

Prerequisites:

- SQL Server Developer Edition 2022 or compatible
- SSMS
- BikeStores source database named `BikeStores`

For guided execution, follow [PROJECT_RUNBOOK.md](PROJECT_RUNBOOK.md).

For deployment through SQLCMD Mode, open the repository root and run:

```sql
:r .\deploy_core.sql
```

Run the validated production pipeline with:

```sql
USE BikeStoresDW;
EXEC metadata.usp_run_bikestores_pipeline;
```

The quality gate throws when an ERROR-level rule fails. WARN-level analytical
limitations remain visible without blocking the pipeline.

## Data Quality and audit

The framework persists completeness, uniqueness, business-rule and financial
reconciliation results in `metadata.data_quality_result`.

Validated master run `12` produced:

- 33 PASS
- 0 blocking ERROR failures
- 1 expected RFM frequency warning

The warning is intentional: every purchasing customer has one completed order,
so Frequency cannot meaningfully distinguish loyalty. See
[Data Quality Framework](docs/data_quality_framework.md).

## Power BI Dashboard

The report contains four user-facing pages and one hidden QA page. The semantic
model uses 49 explicit DAX measures, selection-aware comparison labels and
conditional-format color measures.

### 1. Report Guide

![Report Guide](docs/images/report_guide.png)

### 2. Executive Overview

![Executive Overview](docs/images/executive_overview.png)

### 3. Product & Category Analysis

![Product & Category Analysis](docs/images/product_category_analysis.png)

### 4. Store & Staff Performance

![Store & Staff Performance](docs/images/store_staff_performance.png)

A hidden QA page is retained for KPI, Time Intelligence and filter validation,
but is not displayed as a public report page.

Implementation documentation:

- [Semantic model](powerbi/semantic_model.md)
- [Measure catalog](powerbi/measure_catalog.md)
- [Dashboard specification](powerbi/dashboard_spec.md)

The Power BI report file is available at
[powerbi/BikeStores_Sales_Intelligence.pbix](powerbi/BikeStores_Sales_Intelligence.pbix).

## Advanced analytics

The Python module compares four transparent monthly revenue models using a
six-month time-based holdout:

- Last-value naive
- Three-month moving average
- Twelve-month seasonal naive
- Seasonal-trend linear regression

Run the reproducible sample:

```bash
python -m venv .venv
# Windows: .venv\Scripts\activate
pip install -e .
python -m bikestores_analytics.cli --source sample
python -m unittest discover -s python/tests -v
```

SQL Server extraction requires the optional dependency and environment variables:

```bash
pip install -e ".[sqlserver]"
python -m bikestores_analytics.cli --source sqlserver
```

![Monthly revenue forecast](python/outputs/monthly_revenue_forecast.png)

The selected model achieved MAE $52,026.53 and MAPE 21.07%. This is a directional
baseline, not a production forecast SLA, because only 27 monthly observations
are available.

## Key insights

- 2017 revenue increased approximately 41.05% versus 2016.
- January 2018 is the highest observed month at $381.43K.
- The latest inventory snapshot contains 70 Critical/High combinations, 7.45%
  of 939 store-product rows.
- RFM Frequency is not decision-ready because it has no variation.

See [business insights](docs/business_insights.md) and the
[portfolio case study](docs/portfolio_case_study.md).

## Reliability features

- Separate OLTP and warehouse databases
- Four-decimal financial precision
- Transactional loads and rollback handling
- Idempotent full-refresh strategy for a small source without `updated_at`
- Parent/child ETL audit records
- Persistent quality history with ERROR/WARN severity
- Application lock preventing concurrent master runs
- SQL Server Agent job with retries and initially disabled schedule
- Python validation, unit tests and GitHub Actions CI

## Known limitations

- BikeStores is a small historical sample ending in March 2018.
- Inventory lacks true source event timestamps; captured snapshots are a proxy.
- SQL Server Agent scripts were created but operational Agent service testing was
  intentionally skipped.
- Forecast uncertainty is heuristic and the holdout error is material.
- No profit KPI is reported without cost data.

## Documentation

- [Business requirements](docs/business_requirements.md)
- [KPI dictionary](docs/kpi_dictionary.md)
- [Architecture](docs/architecture.md)
- [Pipeline orchestration](docs/pipeline_orchestration.md)
- [SQL Server Agent](docs/sql_server_agent.md)
- [Issue log](docs/issue_log.md)
- [GitHub publishing guide](docs/github_publish_guide.md)

## Status

The portfolio scope is complete. SQL, Power BI design, quality framework, master
pipeline and Python forecasting have been implemented. SQL Server Agent creation
is included but marked as not operationally validated.

## License

Released under the [MIT License](LICENSE).
