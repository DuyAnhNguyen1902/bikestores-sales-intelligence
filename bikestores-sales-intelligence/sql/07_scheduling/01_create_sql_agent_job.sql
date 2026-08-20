/*
Create or update a SQL Server Agent job for the BikeStores master pipeline.
The daily 02:00 schedule is created DISABLED. Enable it only after a successful
manual Agent test using 02_start_job_test.sql and 03_validate_and_enable.sql.
*/

USE msdb;
GO

SET NOCOUNT ON;

DECLARE @job_name SYSNAME = N'BikeStoresDW - Daily Master Pipeline';
DECLARE @step_name SYSNAME = N'Run Staging to Quality Gate';
DECLARE @schedule_name SYSNAME = N'BikeStoresDW - Daily 02:00';
DECLARE @category_name SYSNAME = N'Data Engineering';
DECLARE @job_id UNIQUEIDENTIFIER;
DECLARE @schedule_id INT;
DECLARE @owner_login SYSNAME = SUSER_SNAME();
DECLARE @active_start_date INT = CONVERT(INT, CONVERT(CHAR(8), GETDATE(), 112));

IF DB_ID('BikeStoresDW') IS NULL
    THROW 50600, 'Database BikeStoresDW does not exist.', 1;

IF OBJECT_ID('BikeStoresDW.metadata.usp_run_bikestores_pipeline', 'P') IS NULL
    THROW 50601, 'Master pipeline procedure does not exist.', 1;

IF NOT EXISTS (
    SELECT 1 FROM msdb.dbo.syscategories
    WHERE category_class = 1 AND name = @category_name
)
BEGIN
    EXEC msdb.dbo.sp_add_category
        @class = N'JOB', @type = N'LOCAL', @name = @category_name;
END;

SELECT @job_id = job_id
FROM msdb.dbo.sysjobs
WHERE name = @job_name;

IF @job_id IS NULL
BEGIN
    EXEC msdb.dbo.sp_add_job
        @job_name = @job_name,
        @enabled = 1,
        @description = N'Runs BikeStores staging, warehouse, marts and blocking Data Quality through one audited master procedure.',
        @category_name = @category_name,
        @owner_login_name = @owner_login,
        @job_id = @job_id OUTPUT;
END
ELSE
BEGIN
    EXEC msdb.dbo.sp_update_job
        @job_id = @job_id,
        @enabled = 1,
        @description = N'Runs BikeStores staging, warehouse, marts and blocking Data Quality through one audited master procedure.',
        @category_name = @category_name,
        @owner_login_name = @owner_login;
END;

IF EXISTS (
    SELECT 1 FROM msdb.dbo.sysjobsteps
    WHERE job_id = @job_id AND step_id = 1
)
BEGIN
    EXEC msdb.dbo.sp_update_jobstep
        @job_id = @job_id,
        @step_id = 1,
        @step_name = @step_name,
        @subsystem = N'TSQL',
        @database_name = N'BikeStoresDW',
        @command = N'SET NOCOUNT ON;
SET XACT_ABORT ON;
EXEC metadata.usp_run_bikestores_pipeline;',
        @retry_attempts = 2,
        @retry_interval = 5,
        @on_success_action = 1,
        @on_fail_action = 2;
END
ELSE
BEGIN
    EXEC msdb.dbo.sp_add_jobstep
        @job_id = @job_id,
        @step_id = 1,
        @step_name = @step_name,
        @subsystem = N'TSQL',
        @database_name = N'BikeStoresDW',
        @command = N'SET NOCOUNT ON;
SET XACT_ABORT ON;
EXEC metadata.usp_run_bikestores_pipeline;',
        @retry_attempts = 2,
        @retry_interval = 5,
        @on_success_action = 1,
        @on_fail_action = 2;
END;

SELECT @schedule_id = schedule_id
FROM msdb.dbo.sysschedules
WHERE name = @schedule_name;

IF @schedule_id IS NULL
BEGIN
    EXEC msdb.dbo.sp_add_schedule
        @schedule_name = @schedule_name,
        @enabled = 0,
        @freq_type = 4,
        @freq_interval = 1,
        @freq_subday_type = 1,
        @active_start_date = @active_start_date,
        @active_start_time = 020000,
        @schedule_id = @schedule_id OUTPUT;
END
ELSE
BEGIN
    EXEC msdb.dbo.sp_update_schedule
        @schedule_id = @schedule_id,
        @freq_type = 4,
        @freq_interval = 1,
        @freq_subday_type = 1,
        @active_start_date = @active_start_date,
        @active_start_time = 020000;
END;

IF NOT EXISTS (
    SELECT 1 FROM msdb.dbo.sysjobschedules
    WHERE job_id = @job_id AND schedule_id = @schedule_id
)
BEGIN
    EXEC msdb.dbo.sp_attach_schedule
        @job_id = @job_id, @schedule_id = @schedule_id;
END;

IF NOT EXISTS (
    SELECT 1 FROM msdb.dbo.sysjobservers WHERE job_id = @job_id
)
BEGIN
    EXEC msdb.dbo.sp_add_jobserver @job_id = @job_id;
END;

SELECT
    j.job_id,
    j.name AS job_name,
    j.enabled AS job_enabled,
    SUSER_SNAME(j.owner_sid) AS owner_login,
    s.schedule_id,
    s.name AS schedule_name,
    s.enabled AS schedule_enabled,
    s.active_start_time
FROM msdb.dbo.sysjobs j
LEFT JOIN msdb.dbo.sysjobschedules js ON js.job_id = j.job_id
LEFT JOIN msdb.dbo.sysschedules s ON s.schedule_id = js.schedule_id
WHERE j.job_id = @job_id;
GO
