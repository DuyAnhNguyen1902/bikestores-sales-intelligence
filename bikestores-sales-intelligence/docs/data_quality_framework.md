# Data Quality Framework

## Objective

Turn the project's manual validation queries into a repeatable quality gate with
historical results. Each execution receives a `run_id`, persists every check and
can stop a production pipeline when a blocking rule fails.

## Metadata model

- `metadata.etl_run`: one audit record per quality execution.
- `metadata.data_quality_result`: one record per check per execution.
- `metadata.vw_data_quality_summary`: run-level PASS/FAIL summary.
- `metadata.usp_run_data_quality`: executes and persists all checks.

For this pipeline, `metadata.etl_run.rows_loaded` means **checks executed** rather
than business rows loaded.

## Severity policy

| Severity | Meaning | Pipeline effect |
|---|---|---|
| `ERROR` | Revenue, completeness, grain or governed-rule failure | Marks the run `FAILED`; throws an error when `@fail_on_error = 1` |
| `WARN` | Analytical limitation that should be disclosed | Persists the warning but does not block the pipeline |

The BikeStores dataset has one completed order per purchasing customer. Therefore
RFM Frequency has no meaningful variation. The framework records
`mart_rfm_frequency_variation` as a warning so an artificial F-score is not
presented as a reliable business segment.

## Check coverage

- Staging: nine source-to-staging row counts, derived flags and amounts, revenue reconciliation.
- Warehouse: dimension/fact counts, fact grain, status/date conformance, revenue reconciliation, inventory snapshot coverage.
- Marts: five grain checks, revenue reconciliation, RFM and inventory coverage, governed risk values, RFM analytical fitness.

## Run order

```sql
-- 1. Create metadata table, indexes and summary view.
:r .\sql\05_quality\00_create_quality_framework.sql

-- 2. Create the procedure and execute a non-blocking development run.
:r .\sql\05_quality\01_run_data_quality.sql

-- 3. Inspect the latest run and failure history.
:r .\sql\05_quality\02_validate_quality_framework.sql
```

If SSMS SQLCMD Mode is not enabled, open and run the three scripts in numeric
order instead of using `:r`.

## Development and production modes

```sql
-- Development: persist failures and return results without throwing.
EXEC metadata.usp_run_data_quality @fail_on_error = 0;

-- Production: fail the job when any ERROR-level check fails.
EXEC metadata.usp_run_data_quality @fail_on_error = 1;
```

Expected result for the validated dataset: all `ERROR` checks pass. The RFM
frequency-variation rule is expected to return one `WARN` failure and does not
make the run fail.

## Operational query

```sql
SELECT TOP (20) *
FROM metadata.vw_data_quality_summary
ORDER BY run_id DESC;
```

This history can later feed an operations dashboard or SQL Server Agent alert.
