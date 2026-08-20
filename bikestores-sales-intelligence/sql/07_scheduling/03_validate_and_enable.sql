/*
Validate the latest Agent outcome and master audit, then enable the daily
02:00 schedule only when both succeeded.
*/

USE msdb;
GO

SET NOCOUNT ON;

DECLARE @job_name SYSNAME = N'BikeStoresDW - Daily Master Pipeline';
DECLARE @schedule_name SYSNAME = N'BikeStoresDW - Daily 02:00';
DECLARE @job_id UNIQUEIDENTIFIER = (
    SELECT job_id FROM msdb.dbo.sysjobs WHERE name = @job_name
);
DECLARE @schedule_id INT = (
    SELECT schedule_id FROM msdb.dbo.sysschedules WHERE name = @schedule_name
);
DECLARE @agent_outcome INT;
DECLARE @master_status VARCHAR(20);

IF @job_id IS NULL OR @schedule_id IS NULL
    THROW 50620, 'Job or schedule does not exist. Run 01_create_sql_agent_job.sql first.', 1;

IF EXISTS (
    SELECT 1
    FROM msdb.dbo.sysjobactivity a
    WHERE a.session_id = (SELECT MAX(session_id) FROM msdb.dbo.syssessions)
      AND a.job_id = @job_id
      AND a.start_execution_date IS NOT NULL
      AND a.stop_execution_date IS NULL
)
    THROW 50621, 'Job is still running. Wait and rerun this validation script.', 1;

SELECT TOP (1) @agent_outcome = run_status
FROM msdb.dbo.sysjobhistory
WHERE job_id = @job_id AND step_id = 0
ORDER BY instance_id DESC;

IF @agent_outcome IS NULL
    THROW 50622, 'No completed SQL Server Agent test history exists.', 1;

SELECT TOP (1) @master_status = run_status
FROM BikeStoresDW.metadata.etl_run
WHERE pipeline_name = 'metadata.usp_run_bikestores_pipeline'
ORDER BY run_id DESC;

IF @agent_outcome <> 1 OR @master_status <> 'SUCCESS'
    THROW 50623, 'Latest Agent test or master pipeline did not succeed. Schedule remains disabled.', 1;

EXEC msdb.dbo.sp_update_schedule
    @schedule_id = @schedule_id, @enabled = 1;

SELECT TOP (1)
    j.name AS job_name,
    CASE h.run_status
        WHEN 0 THEN 'FAILED' WHEN 1 THEN 'SUCCEEDED'
        WHEN 2 THEN 'RETRY' WHEN 3 THEN 'CANCELED'
        WHEN 4 THEN 'IN PROGRESS' ELSE 'UNKNOWN'
    END AS latest_agent_outcome,
    h.run_date,
    h.run_time,
    h.run_duration,
    h.message
FROM msdb.dbo.sysjobs j
JOIN msdb.dbo.sysjobhistory h ON h.job_id = j.job_id AND h.step_id = 0
WHERE j.job_id = @job_id
ORDER BY h.instance_id DESC;

SELECT
    s.name AS schedule_name,
    s.enabled AS schedule_enabled,
    s.freq_type,
    s.freq_interval,
    s.active_start_date,
    s.active_start_time
FROM msdb.dbo.sysschedules s
WHERE s.schedule_id = @schedule_id;

SELECT TOP (1) *
FROM BikeStoresDW.metadata.vw_master_pipeline_history
ORDER BY master_run_id DESC;
GO
