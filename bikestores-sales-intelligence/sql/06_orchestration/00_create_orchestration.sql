/* Create orchestration metadata used to link a master run to its child runs. */

USE BikeStoresDW;
GO

SET NOCOUNT ON;

IF OBJECT_ID('metadata.etl_run', 'U') IS NULL
    THROW 50500, 'metadata.etl_run does not exist. Run the staging setup first.', 1;
GO

IF OBJECT_ID('metadata.pipeline_step_run', 'U') IS NULL
BEGIN
    CREATE TABLE metadata.pipeline_step_run (
        master_run_id BIGINT NOT NULL,
        step_order TINYINT NOT NULL,
        step_name VARCHAR(100) NOT NULL,
        child_run_id BIGINT NULL,
        step_status VARCHAR(20) NOT NULL,
        started_at DATETIME2(3) NOT NULL,
        ended_at DATETIME2(3) NULL,
        rows_processed BIGINT NOT NULL
            CONSTRAINT DF_pipeline_step_rows DEFAULT (0),
        error_number INT NULL,
        error_message NVARCHAR(4000) NULL,
        CONSTRAINT PK_pipeline_step_run PRIMARY KEY (master_run_id, step_order),
        CONSTRAINT FK_pipeline_step_master FOREIGN KEY (master_run_id)
            REFERENCES metadata.etl_run(run_id),
        CONSTRAINT FK_pipeline_step_child FOREIGN KEY (child_run_id)
            REFERENCES metadata.etl_run(run_id),
        CONSTRAINT CK_pipeline_step_status CHECK
            (step_status IN ('RUNNING', 'SUCCESS', 'FAILED'))
    );

    CREATE INDEX IX_pipeline_step_child_run
        ON metadata.pipeline_step_run (child_run_id)
        WHERE child_run_id IS NOT NULL;
END;
GO

CREATE OR ALTER VIEW metadata.vw_master_pipeline_history
AS
SELECT
    r.run_id AS master_run_id,
    r.started_at,
    r.ended_at,
    r.run_status,
    r.rows_loaded AS business_rows_processed,
    COUNT(s.step_order) AS total_steps,
    SUM(CASE WHEN s.step_status = 'SUCCESS' THEN 1 ELSE 0 END) AS successful_steps,
    SUM(CASE WHEN s.step_status = 'FAILED' THEN 1 ELSE 0 END) AS failed_steps,
    r.error_number,
    r.error_message
FROM metadata.etl_run r
LEFT JOIN metadata.pipeline_step_run s ON s.master_run_id = r.run_id
WHERE r.pipeline_name = 'metadata.usp_run_bikestores_pipeline'
GROUP BY r.run_id, r.started_at, r.ended_at, r.run_status, r.rows_loaded,
         r.error_number, r.error_message;
GO

SELECT
    OBJECT_ID('metadata.pipeline_step_run', 'U') AS step_table_id,
    OBJECT_ID('metadata.vw_master_pipeline_history', 'V') AS history_view_id;
GO
