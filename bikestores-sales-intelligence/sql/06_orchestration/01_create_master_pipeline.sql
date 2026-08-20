/*
Create a fail-fast master pipeline:
Staging -> Warehouse -> Data Marts -> Blocking Data Quality.

The application lock prevents overlapping full-refresh executions.
*/

USE BikeStoresDW;
GO

CREATE OR ALTER PROCEDURE metadata.usp_run_bikestores_pipeline
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @master_run_id BIGINT;
    DECLARE @master_started_at DATETIME2(3) = SYSUTCDATETIME();
    DECLARE @current_step TINYINT = 0;
    DECLARE @current_pipeline VARCHAR(100) = NULL;
    DECLARE @child_run_id BIGINT = NULL;
    DECLARE @business_rows BIGINT = 0;
    DECLARE @lock_result INT;
    DECLARE @lock_acquired BIT = 0;

    INSERT metadata.etl_run (pipeline_name, started_at, run_status, rows_loaded)
    VALUES ('metadata.usp_run_bikestores_pipeline', @master_started_at, 'RUNNING', 0);

    SET @master_run_id = SCOPE_IDENTITY();

    BEGIN TRY
        EXEC @lock_result = sys.sp_getapplock
            @Resource = 'BikeStoresDW.MasterPipeline',
            @LockMode = 'Exclusive',
            @LockOwner = 'Session',
            @LockTimeout = 0;

        IF @lock_result < 0
            THROW 50510, 'Another BikeStores master pipeline is already running.', 1;

        SET @lock_acquired = 1;

        IF OBJECT_ID('stg.usp_load_bikestores', 'P') IS NULL
            THROW 50511, 'Missing procedure stg.usp_load_bikestores.', 1;
        IF OBJECT_ID('dw.usp_load_bikestores', 'P') IS NULL
            THROW 50512, 'Missing procedure dw.usp_load_bikestores.', 1;
        IF OBJECT_ID('mart.usp_refresh_bikestores', 'P') IS NULL
            THROW 50513, 'Missing procedure mart.usp_refresh_bikestores.', 1;
        IF OBJECT_ID('metadata.usp_run_data_quality', 'P') IS NULL
            THROW 50514, 'Missing procedure metadata.usp_run_data_quality.', 1;

        /* Step 1: staging */
        SET @current_step = 1;
        SET @current_pipeline = 'stg.usp_load_bikestores';
        SET @child_run_id = NULL;

        INSERT metadata.pipeline_step_run
            (master_run_id, step_order, step_name, step_status, started_at)
        VALUES (@master_run_id, @current_step, @current_pipeline, 'RUNNING', SYSUTCDATETIME());

        EXEC stg.usp_load_bikestores;

        SELECT TOP (1) @child_run_id = run_id
        FROM metadata.etl_run
        WHERE pipeline_name = @current_pipeline AND run_id > @master_run_id
        ORDER BY run_id DESC;

        IF @child_run_id IS NULL
            THROW 50515, 'Staging completed without a child audit record.', 1;

        UPDATE s
        SET child_run_id = r.run_id, step_status = r.run_status,
            ended_at = r.ended_at, rows_processed = r.rows_loaded,
            error_number = r.error_number, error_message = r.error_message
        FROM metadata.pipeline_step_run s
        JOIN metadata.etl_run r ON r.run_id = @child_run_id
        WHERE s.master_run_id = @master_run_id AND s.step_order = @current_step;

        SELECT @business_rows += rows_loaded FROM metadata.etl_run WHERE run_id = @child_run_id;

        /* Step 2: dimensional warehouse */
        SET @current_step = 2;
        SET @current_pipeline = 'dw.usp_load_bikestores';
        SET @child_run_id = NULL;

        INSERT metadata.pipeline_step_run
            (master_run_id, step_order, step_name, step_status, started_at)
        VALUES (@master_run_id, @current_step, @current_pipeline, 'RUNNING', SYSUTCDATETIME());

        EXEC dw.usp_load_bikestores;

        SELECT TOP (1) @child_run_id = run_id
        FROM metadata.etl_run
        WHERE pipeline_name = @current_pipeline AND run_id > @master_run_id
        ORDER BY run_id DESC;

        IF @child_run_id IS NULL
            THROW 50516, 'Warehouse completed without a child audit record.', 1;

        UPDATE s
        SET child_run_id = r.run_id, step_status = r.run_status,
            ended_at = r.ended_at, rows_processed = r.rows_loaded,
            error_number = r.error_number, error_message = r.error_message
        FROM metadata.pipeline_step_run s
        JOIN metadata.etl_run r ON r.run_id = @child_run_id
        WHERE s.master_run_id = @master_run_id AND s.step_order = @current_step;

        SELECT @business_rows += rows_loaded FROM metadata.etl_run WHERE run_id = @child_run_id;

        /* Step 3: analytical marts */
        SET @current_step = 3;
        SET @current_pipeline = 'mart.usp_refresh_bikestores';
        SET @child_run_id = NULL;

        INSERT metadata.pipeline_step_run
            (master_run_id, step_order, step_name, step_status, started_at)
        VALUES (@master_run_id, @current_step, @current_pipeline, 'RUNNING', SYSUTCDATETIME());

        EXEC mart.usp_refresh_bikestores;

        SELECT TOP (1) @child_run_id = run_id
        FROM metadata.etl_run
        WHERE pipeline_name = @current_pipeline AND run_id > @master_run_id
        ORDER BY run_id DESC;

        IF @child_run_id IS NULL
            THROW 50517, 'Mart refresh completed without a child audit record.', 1;

        UPDATE s
        SET child_run_id = r.run_id, step_status = r.run_status,
            ended_at = r.ended_at, rows_processed = r.rows_loaded,
            error_number = r.error_number, error_message = r.error_message
        FROM metadata.pipeline_step_run s
        JOIN metadata.etl_run r ON r.run_id = @child_run_id
        WHERE s.master_run_id = @master_run_id AND s.step_order = @current_step;

        SELECT @business_rows += rows_loaded FROM metadata.etl_run WHERE run_id = @child_run_id;

        /* Step 4: production blocking quality gate */
        SET @current_step = 4;
        SET @current_pipeline = 'metadata.usp_run_data_quality';
        SET @child_run_id = NULL;

        INSERT metadata.pipeline_step_run
            (master_run_id, step_order, step_name, step_status, started_at)
        VALUES (@master_run_id, @current_step, @current_pipeline, 'RUNNING', SYSUTCDATETIME());

        EXEC metadata.usp_run_data_quality @fail_on_error = 1;

        SELECT TOP (1) @child_run_id = run_id
        FROM metadata.etl_run
        WHERE pipeline_name = @current_pipeline AND run_id > @master_run_id
        ORDER BY run_id DESC;

        IF @child_run_id IS NULL
            THROW 50518, 'Data Quality completed without a child audit record.', 1;

        UPDATE s
        SET child_run_id = r.run_id, step_status = r.run_status,
            ended_at = r.ended_at, rows_processed = r.rows_loaded,
            error_number = r.error_number, error_message = r.error_message
        FROM metadata.pipeline_step_run s
        JOIN metadata.etl_run r ON r.run_id = @child_run_id
        WHERE s.master_run_id = @master_run_id AND s.step_order = @current_step;

        UPDATE metadata.etl_run
        SET ended_at = SYSUTCDATETIME(), run_status = 'SUCCESS',
            rows_loaded = @business_rows
        WHERE run_id = @master_run_id;

        IF @lock_acquired = 1
            EXEC sys.sp_releaseapplock
                @Resource = 'BikeStoresDW.MasterPipeline', @LockOwner = 'Session';

        SELECT * FROM metadata.vw_master_pipeline_history
        WHERE master_run_id = @master_run_id;

        SELECT master_run_id, step_order, step_name, child_run_id, step_status,
            started_at, ended_at, rows_processed, error_number, error_message
        FROM metadata.pipeline_step_run
        WHERE master_run_id = @master_run_id
        ORDER BY step_order;
    END TRY
    BEGIN CATCH
        DECLARE @error_number INT = ERROR_NUMBER();
        DECLARE @error_message NVARCHAR(4000) = ERROR_MESSAGE();

        IF @current_step > 0
        BEGIN
            SELECT TOP (1) @child_run_id = run_id
            FROM metadata.etl_run
            WHERE pipeline_name = @current_pipeline AND run_id > @master_run_id
            ORDER BY run_id DESC;

            UPDATE metadata.pipeline_step_run
            SET child_run_id = @child_run_id,
                step_status = 'FAILED', ended_at = SYSUTCDATETIME(),
                error_number = @error_number, error_message = @error_message
            WHERE master_run_id = @master_run_id AND step_order = @current_step;
        END;

        UPDATE metadata.etl_run
        SET ended_at = SYSUTCDATETIME(), run_status = 'FAILED',
            rows_loaded = @business_rows,
            error_number = @error_number, error_message = @error_message
        WHERE run_id = @master_run_id;

        IF @lock_acquired = 1
            EXEC sys.sp_releaseapplock
                @Resource = 'BikeStoresDW.MasterPipeline', @LockOwner = 'Session';

        THROW;
    END CATCH;
END;
GO

SELECT OBJECT_ID('metadata.usp_run_bikestores_pipeline', 'P') AS master_pipeline_procedure_id;
GO
