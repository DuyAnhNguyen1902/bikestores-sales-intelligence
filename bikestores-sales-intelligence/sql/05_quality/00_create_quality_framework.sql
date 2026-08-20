/*
Purpose: Create persistent data-quality metadata objects.
Target: BikeStoresDW on Microsoft SQL Server 2016+.
Run once before 01_run_data_quality.sql.
*/

USE BikeStoresDW;
GO

SET NOCOUNT ON;

IF SCHEMA_ID('metadata') IS NULL
    THROW 50400, 'Schema metadata does not exist. Run sql/02_staging/00_create_schemas_and_metadata.sql first.', 1;

IF OBJECT_ID('metadata.etl_run', 'U') IS NULL
    THROW 50401, 'Table metadata.etl_run does not exist.', 1;
GO

IF OBJECT_ID('metadata.data_quality_result', 'U') IS NULL
BEGIN
    CREATE TABLE metadata.data_quality_result (
        result_id BIGINT IDENTITY(1,1) NOT NULL,
        run_id BIGINT NOT NULL,
        data_layer VARCHAR(20) NOT NULL,
        check_name VARCHAR(150) NOT NULL,
        severity VARCHAR(10) NOT NULL,
        expected_value DECIMAL(38,4) NULL,
        actual_value DECIMAL(38,4) NULL,
        difference_value DECIMAL(38,4) NULL,
        threshold_value DECIMAL(38,4) NOT NULL
            CONSTRAINT DF_data_quality_result_threshold DEFAULT (0),
        failed_rows BIGINT NOT NULL,
        check_status VARCHAR(10) NOT NULL,
        check_message NVARCHAR(1000) NULL,
        checked_at DATETIME2(3) NOT NULL
            CONSTRAINT DF_data_quality_result_checked_at DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT PK_data_quality_result PRIMARY KEY CLUSTERED (result_id),
        CONSTRAINT FK_data_quality_result_run FOREIGN KEY (run_id)
            REFERENCES metadata.etl_run(run_id),
        CONSTRAINT UQ_data_quality_result_run_check UNIQUE (run_id, check_name),
        CONSTRAINT CK_data_quality_result_layer CHECK
            (data_layer IN ('SOURCE', 'STAGING', 'WAREHOUSE', 'MART')),
        CONSTRAINT CK_data_quality_result_severity CHECK
            (severity IN ('ERROR', 'WARN')),
        CONSTRAINT CK_data_quality_result_status CHECK
            (check_status IN ('PASS', 'FAIL')),
        CONSTRAINT CK_data_quality_result_failed_rows CHECK (failed_rows >= 0)
    );

    CREATE INDEX IX_data_quality_result_run_status
        ON metadata.data_quality_result (run_id, check_status, severity)
        INCLUDE (data_layer, check_name, failed_rows, difference_value);

    CREATE INDEX IX_data_quality_result_check_history
        ON metadata.data_quality_result (check_name, checked_at DESC)
        INCLUDE (run_id, check_status, actual_value, difference_value);
END;
GO

CREATE OR ALTER VIEW metadata.vw_data_quality_summary
AS
SELECT
    r.run_id,
    r.pipeline_name,
    r.started_at,
    r.ended_at,
    r.run_status,
    COUNT_BIG(q.result_id) AS total_checks,
    SUM(CASE WHEN q.check_status = 'PASS' THEN 1 ELSE 0 END) AS passed_checks,
    SUM(CASE WHEN q.check_status = 'FAIL' THEN 1 ELSE 0 END) AS failed_checks,
    SUM(CASE WHEN q.check_status = 'FAIL' AND q.severity = 'ERROR' THEN 1 ELSE 0 END) AS failed_error_checks,
    SUM(CASE WHEN q.check_status = 'FAIL' AND q.severity = 'WARN' THEN 1 ELSE 0 END) AS failed_warning_checks
FROM metadata.etl_run r
LEFT JOIN metadata.data_quality_result q ON q.run_id = r.run_id
WHERE r.pipeline_name = 'metadata.usp_run_data_quality'
GROUP BY r.run_id, r.pipeline_name, r.started_at, r.ended_at, r.run_status;
GO

SELECT
    OBJECT_ID('metadata.data_quality_result', 'U') AS result_table_id,
    OBJECT_ID('metadata.vw_data_quality_summary', 'V') AS summary_view_id;
GO
