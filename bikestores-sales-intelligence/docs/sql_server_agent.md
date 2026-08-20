# SQL Server Agent Scheduling

## Configuration

- Job: `BikeStoresDW - Daily Master Pipeline`
- Step: `Run Staging to Quality Gate`
- Command: `EXEC metadata.usp_run_bikestores_pipeline`
- Retry: two attempts, five-minute interval
- Schedule: daily at 02:00 server local time
- Initial schedule state: disabled until a successful Agent test

## Safe activation sequence

1. `sql/07_scheduling/00_check_sql_agent.sql`
2. Start the SQL Server Agent service if it is not running.
3. `sql/07_scheduling/01_create_sql_agent_job.sql`
4. `sql/07_scheduling/02_start_job_test.sql`
5. Wait for completion in SQL Server Agent Job Activity Monitor.
6. `sql/07_scheduling/03_validate_and_enable.sql`

The final script enables the schedule only when both the SQL Server Agent job
outcome and the latest BikeStores master audit are successful.

## Monitoring

SQL Server Agent shows scheduler-level retries and job history. Business-level
audit remains in:

- `metadata.vw_master_pipeline_history`
- `metadata.pipeline_step_run`
- `metadata.vw_data_quality_summary`

This separation is intentional: Agent controls execution, while BikeStoresDW
metadata explains which data layer failed and why.
