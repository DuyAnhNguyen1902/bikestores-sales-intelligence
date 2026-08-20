# BikeStores Sales Intelligence — Runbook

## 1. Prerequisites

- SQL Server with the source database named `BikeStores`.
- Permission to create and use `BikeStoresDW`.
- SSMS for SQL execution.
- Power BI Desktop for the semantic model and report.

## 2. SQL execution order

Open and run each script in numeric order:

1. `sql/01_profiling/01_dataset_overview.sql`
2. `sql/01_profiling/02_null_profile.sql`
3. `sql/01_profiling/03_duplicates_and_integrity.sql`
4. `sql/01_profiling/04_business_rule_checks.sql`
5. `sql/01_profiling/05_baseline_reconciliation.sql`
6. `sql/02_staging/00_create_schemas_and_metadata.sql`
7. `sql/02_staging/01_create_staging_tables.sql`
8. `sql/02_staging/01b_upgrade_financial_precision.sql`
9. `sql/02_staging/02_load_staging.sql`
10. `sql/02_staging/03_validate_staging.sql`
11. `sql/03_warehouse/00_create_star_schema.sql`
12. `sql/03_warehouse/01_load_warehouse.sql`
13. `sql/03_warehouse/02_validate_warehouse.sql`
14. `sql/04_data_marts/00_create_data_marts.sql`
15. `sql/04_data_marts/01_load_data_marts.sql`
16. `sql/04_data_marts/02_validate_data_marts.sql`
17. `sql/05_quality/00_create_quality_framework.sql`
18. `sql/05_quality/01_run_data_quality.sql`
19. `sql/05_quality/02_validate_quality_framework.sql`
20. `powerbi/00_create_semantic_views.sql`
21. `sql/06_orchestration/00_create_orchestration.sql`
22. `sql/06_orchestration/01_create_master_pipeline.sql`
23. `sql/06_orchestration/02_run_and_validate_pipeline.sql`
24. `sql/07_scheduling/00_check_sql_agent.sql`
25. `sql/07_scheduling/01_create_sql_agent_job.sql`
26. `sql/07_scheduling/02_start_job_test.sql`
27. `sql/07_scheduling/03_validate_and_enable.sql`

## 3. Expected validated baseline

- Staging rows loaded: 9,071.
- Initial warehouse build: 11,459 rows affected.
- Validated idempotent master rerun: 7,440 warehouse rows affected.
- Mart rows loaded: 5,458.
- Total Orders: 1,615.
- Completed Orders: 1,445.
- Net Revenue: 6,662,615.2441.
- All ERROR-level data-quality rules pass.
- The RFM frequency-variation WARN is expected because each purchasing customer
  has only one completed order in this sample.

## 4. Power BI build order

1. Follow `powerbi/semantic_model.md` to load tables and create relationships.
2. Create the date columns in `powerbi/calculated_columns.dax` as calculated columns.
3. Create the 49 measures from `powerbi/measures.dax` in `_Measures`.
4. Apply formats and display folders from `powerbi/measure_catalog.md`.
5. Reproduce the final pages from `powerbi/dashboard_spec.md`.
6. Validate the hidden QA page before publishing.

The archive contains SQL, DAX and documentation. A `.pbix` file is not included
because Power BI Desktop report binaries were not present in the workspace.

## 5. Advanced analytics

```bash
python -m venv .venv
# Windows: .venv\Scripts\activate
pip install -e .
python -m unittest discover -s python/tests -v
python -m bikestores_analytics.cli --source sample
```

To read directly from SQL Server, configure `.env.example` values as environment
variables and install `pip install -e ".[sqlserver]"`.

## 6. Production quality gate

Development inspection:

```sql
EXEC metadata.usp_run_data_quality @fail_on_error = 0;
```

Production blocking mode:

```sql
EXEC metadata.usp_run_data_quality @fail_on_error = 1;
```
