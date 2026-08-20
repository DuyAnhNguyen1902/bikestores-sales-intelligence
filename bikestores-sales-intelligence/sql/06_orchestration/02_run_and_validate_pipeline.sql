/* Execute the master pipeline once and inspect its parent/child audit records. */

USE BikeStoresDW;
GO

SET NOCOUNT ON;

EXEC metadata.usp_run_bikestores_pipeline;
GO

DECLARE @latest_master_run_id BIGINT = (
    SELECT MAX(run_id)
    FROM metadata.etl_run
    WHERE pipeline_name = 'metadata.usp_run_bikestores_pipeline'
);

SELECT *
FROM metadata.vw_master_pipeline_history
WHERE master_run_id = @latest_master_run_id;

SELECT
    master_run_id, step_order, step_name, child_run_id, step_status,
    started_at, ended_at, rows_processed, error_number, error_message
FROM metadata.pipeline_step_run
WHERE master_run_id = @latest_master_run_id
ORDER BY step_order;

SELECT TOP (20)
    run_id, pipeline_name, started_at, ended_at, run_status,
    rows_loaded, error_number, error_message
FROM metadata.etl_run
WHERE run_id >= @latest_master_run_id
ORDER BY run_id;
GO
