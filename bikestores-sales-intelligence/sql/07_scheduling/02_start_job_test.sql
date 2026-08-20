/* Start one SQL Server Agent test run. The schedule remains disabled. */

USE msdb;
GO

SET NOCOUNT ON;

DECLARE @job_name SYSNAME = N'BikeStoresDW - Daily Master Pipeline';
DECLARE @job_id UNIQUEIDENTIFIER = (
    SELECT job_id FROM msdb.dbo.sysjobs WHERE name = @job_name
);

IF @job_id IS NULL
    THROW 50610, 'BikeStores SQL Server Agent job does not exist.', 1;

IF EXISTS (
    SELECT 1
    FROM msdb.dbo.sysjobactivity a
    WHERE a.session_id = (SELECT MAX(session_id) FROM msdb.dbo.syssessions)
      AND a.job_id = @job_id
      AND a.start_execution_date IS NOT NULL
      AND a.stop_execution_date IS NULL
)
    THROW 50611, 'The BikeStores SQL Server Agent job is already running.', 1;

EXEC msdb.dbo.sp_start_job @job_id = @job_id;

SELECT
    @job_name AS job_name,
    'START_REQUESTED' AS test_status,
    GETDATE() AS requested_at,
    'Wait for the job to finish, then run 03_validate_and_enable.sql.' AS next_action;
GO
