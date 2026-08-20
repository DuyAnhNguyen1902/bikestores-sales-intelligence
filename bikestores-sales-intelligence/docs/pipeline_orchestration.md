# Master Pipeline Orchestration

## Execution flow

```text
stg.usp_load_bikestores
          |
          v
dw.usp_load_bikestores
          |
          v
mart.usp_refresh_bikestores
          |
          v
metadata.usp_run_data_quality (@fail_on_error = 1)
```

The master procedure uses fail-fast execution: the next layer runs only when the
current layer succeeds. An exclusive SQL Server application lock prevents two
full-refresh pipelines from running at the same time.

## Audit model

- `metadata.etl_run`: parent master run and individual child runs.
- `metadata.pipeline_step_run`: links each master run to its four child steps.
- `metadata.vw_master_pipeline_history`: one-row operational summary per master run.

The master `rows_loaded` value includes business rows processed by Staging,
Warehouse and Marts. The 34 Data Quality checks are recorded on their own child
run and are not added to the master business-row total.

## Run order

1. `sql/06_orchestration/00_create_orchestration.sql`
2. `sql/06_orchestration/01_create_master_pipeline.sql`
3. `sql/06_orchestration/02_run_and_validate_pipeline.sql`

After validation, SQL Server Agent can schedule this single command:

```sql
USE BikeStoresDW;
EXEC metadata.usp_run_bikestores_pipeline;
```

## Validated execution

Master run `12` completed successfully on 2026-08-20:

| Step | Child run | Status | Rows/checks processed |
|---|---:|---|---:|
| Staging | 13 | SUCCESS | 9,071 |
| Warehouse | 14 | SUCCESS | 7,440 |
| Data Marts | 15 | SUCCESS | 5,458 |
| Data Quality | 16 | SUCCESS | 34 checks |

The master audit recorded 21,969 business rows processed, four successful steps
and zero failed steps. Data Quality returned 33 PASS, zero ERROR failures and
one expected non-blocking RFM warning.
