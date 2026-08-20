/* Validate the latest persisted data-quality run and inspect failure history. */

USE BikeStoresDW;
GO

SET NOCOUNT ON;

DECLARE @latest_run_id BIGINT = (
    SELECT MAX(run_id)
    FROM metadata.etl_run
    WHERE pipeline_name = 'metadata.usp_run_data_quality'
);

IF @latest_run_id IS NULL
    THROW 50430, 'No data-quality run exists. Run 01_run_data_quality.sql first.', 1;

SELECT *
FROM metadata.vw_data_quality_summary
WHERE run_id = @latest_run_id;

SELECT
    data_layer, check_name, severity, expected_value, actual_value,
    difference_value, threshold_value, failed_rows, check_status, check_message
FROM metadata.data_quality_result
WHERE run_id = @latest_run_id
ORDER BY CASE check_status WHEN 'FAIL' THEN 0 ELSE 1 END,
         CASE severity WHEN 'ERROR' THEN 0 ELSE 1 END,
         data_layer, check_name;

SELECT TOP (100)
    q.checked_at, q.run_id, q.data_layer, q.check_name, q.severity,
    q.actual_value, q.difference_value, q.failed_rows, q.check_status
FROM metadata.data_quality_result q
WHERE q.check_status = 'FAIL'
ORDER BY q.checked_at DESC, q.result_id DESC;
GO
