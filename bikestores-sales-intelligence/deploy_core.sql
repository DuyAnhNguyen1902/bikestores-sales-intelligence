/*
SQLCMD deployment entry point.
Open from the repository root in SSMS, enable SQLCMD Mode, then execute.
SQL Server Agent creation is intentionally excluded; see sql/07_scheduling.
*/

:ON ERROR EXIT

:r .\sql\02_staging\00_create_schemas_and_metadata.sql
:r .\sql\02_staging\01_create_staging_tables.sql
:r .\sql\02_staging\01b_upgrade_financial_precision.sql
:r .\sql\02_staging\02_load_staging.sql
:r .\sql\02_staging\03_validate_staging.sql

:r .\sql\03_warehouse\00_create_star_schema.sql
:r .\sql\03_warehouse\01_load_warehouse.sql
:r .\sql\03_warehouse\02_validate_warehouse.sql

:r .\sql\04_data_marts\00_create_data_marts.sql
:r .\sql\04_data_marts\01_load_data_marts.sql
:r .\sql\04_data_marts\02_validate_data_marts.sql

:r .\sql\05_quality\00_create_quality_framework.sql
:r .\sql\05_quality\01_run_data_quality.sql
:r .\sql\05_quality\02_validate_quality_framework.sql

:r .\sql\06_orchestration\00_create_orchestration.sql
:r .\sql\06_orchestration\01_create_master_pipeline.sql

:r .\powerbi\00_create_semantic_views.sql
