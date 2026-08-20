/* Verify SQL Server edition, SQL Server Agent state and orchestration prerequisites. */

USE master;
GO

SET NOCOUNT ON;

SELECT
    SERVERPROPERTY('Edition') AS sql_server_edition,
    SERVERPROPERTY('ProductVersion') AS product_version,
    SERVERPROPERTY('ProductLevel') AS product_level,
    SERVERPROPERTY('EngineEdition') AS engine_edition,
    SYSDATETIMEOFFSET() AS server_local_time,
    SYSUTCDATETIME() AS utc_time,
    DATEPART(TZOFFSET, SYSDATETIMEOFFSET()) AS server_utc_offset_minutes;

SELECT
    servicename,
    status_desc,
    startup_type_desc,
    service_account,
    last_startup_time
FROM sys.dm_server_services
WHERE servicename LIKE 'SQL Server Agent%';

SELECT
    DB_ID('BikeStoresDW') AS warehouse_database_id,
    OBJECT_ID('BikeStoresDW.metadata.usp_run_bikestores_pipeline', 'P') AS master_pipeline_procedure_id;
GO
