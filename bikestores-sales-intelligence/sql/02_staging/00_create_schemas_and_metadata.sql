/*
Purpose: Create the separate BikeStoresDW database, analytics schemas and ETL audit table.
Target: Microsoft SQL Server 2016+.
Run once before creating staging tables.
*/

USE master;
GO

SET NOCOUNT ON;

IF DB_ID('BikeStores') IS NULL
    THROW 50000, 'Source database BikeStores does not exist on this SQL Server instance.', 1;

IF DB_ID('BikeStoresDW') IS NULL
    EXEC('CREATE DATABASE BikeStoresDW');
GO

USE BikeStoresDW;
GO

IF SCHEMA_ID('stg') IS NULL EXEC('CREATE SCHEMA stg');
IF SCHEMA_ID('dw') IS NULL EXEC('CREATE SCHEMA dw');
IF SCHEMA_ID('mart') IS NULL EXEC('CREATE SCHEMA mart');
IF SCHEMA_ID('metadata') IS NULL EXEC('CREATE SCHEMA metadata');
GO

IF OBJECT_ID('metadata.etl_run', 'U') IS NULL
BEGIN
    CREATE TABLE metadata.etl_run (
        run_id BIGINT IDENTITY(1,1) NOT NULL,
        pipeline_name VARCHAR(100) NOT NULL,
        started_at DATETIME2(3) NOT NULL,
        ended_at DATETIME2(3) NULL,
        run_status VARCHAR(20) NOT NULL,
        rows_loaded BIGINT NOT NULL CONSTRAINT DF_etl_run_rows_loaded DEFAULT (0),
        error_number INT NULL,
        error_message NVARCHAR(4000) NULL,
        CONSTRAINT PK_etl_run PRIMARY KEY CLUSTERED (run_id),
        CONSTRAINT CK_etl_run_status CHECK (run_status IN ('RUNNING', 'SUCCESS', 'FAILED'))
    );

    CREATE INDEX IX_etl_run_pipeline_started
        ON metadata.etl_run (pipeline_name, started_at DESC);
END;
GO

SELECT
    DB_NAME() AS current_database,
    DB_ID('BikeStores') AS source_database_id,
    DB_ID('BikeStoresDW') AS warehouse_database_id,
    SCHEMA_ID('stg') AS stg_schema_id,
    SCHEMA_ID('dw') AS dw_schema_id,
    SCHEMA_ID('mart') AS mart_schema_id,
    SCHEMA_ID('metadata') AS metadata_schema_id,
    OBJECT_ID('metadata.etl_run', 'U') AS etl_run_object_id;
GO
