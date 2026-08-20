/*
Purpose: Create an auditable, transactional full-refresh staging load.
Reason for full refresh: sample source is small and has no reliable updated_at field.
*/

USE BikeStoresDW;
GO

IF SCHEMA_ID('stg') IS NULL
    THROW 50001, 'Schema stg does not exist. Run 00_create_schemas_and_metadata.sql first in the BikeStores database.', 1;

IF OBJECT_ID('metadata.etl_run', 'U') IS NULL
    THROW 50002, 'Audit table metadata.etl_run does not exist. Run 00_create_schemas_and_metadata.sql first.', 1;

IF OBJECT_ID('stg.customers', 'U') IS NULL
    THROW 50003, 'Staging tables do not exist. Run 01_create_staging_tables.sql before loading.', 1;
GO

CREATE OR ALTER PROCEDURE stg.usp_load_bikestores
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @run_id BIGINT;
    DECLARE @rows_loaded BIGINT = 0;
    DECLARE @loaded_at DATETIME2(3) = SYSUTCDATETIME();

    INSERT INTO metadata.etl_run (pipeline_name, started_at, run_status)
    VALUES ('stg.usp_load_bikestores', @loaded_at, 'RUNNING');

    SET @run_id = SCOPE_IDENTITY();

    BEGIN TRY
        BEGIN TRANSACTION;

        TRUNCATE TABLE stg.order_items;
        TRUNCATE TABLE stg.orders;
        TRUNCATE TABLE stg.stocks;
        TRUNCATE TABLE stg.products;
        TRUNCATE TABLE stg.categories;
        TRUNCATE TABLE stg.brands;
        TRUNCATE TABLE stg.staffs;
        TRUNCATE TABLE stg.stores;
        TRUNCATE TABLE stg.customers;

        INSERT INTO stg.customers (
            customer_id, first_name, last_name, full_name, phone, email,
            street, city, state, zip_code, loaded_at
        )
        SELECT
            customer_id,
            LTRIM(RTRIM(first_name)),
            LTRIM(RTRIM(last_name)),
            CONCAT(LTRIM(RTRIM(first_name)), ' ', LTRIM(RTRIM(last_name))),
            NULLIF(LTRIM(RTRIM(phone)), ''),
            LOWER(LTRIM(RTRIM(email))),
            NULLIF(LTRIM(RTRIM(street)), ''),
            NULLIF(LTRIM(RTRIM(city)), ''),
            UPPER(NULLIF(LTRIM(RTRIM(state)), '')),
            NULLIF(LTRIM(RTRIM(zip_code)), ''),
            @loaded_at
        FROM BikeStores.sales.customers;
        SET @rows_loaded += @@ROWCOUNT;

        INSERT INTO stg.stores (store_id, store_name, phone, email, street, city, state, zip_code, loaded_at)
        SELECT store_id, LTRIM(RTRIM(store_name)), NULLIF(LTRIM(RTRIM(phone)), ''),
               LOWER(NULLIF(LTRIM(RTRIM(email)), '')), NULLIF(LTRIM(RTRIM(street)), ''),
               NULLIF(LTRIM(RTRIM(city)), ''), UPPER(NULLIF(LTRIM(RTRIM(state)), '')),
               NULLIF(LTRIM(RTRIM(zip_code)), ''), @loaded_at
        FROM BikeStores.sales.stores;
        SET @rows_loaded += @@ROWCOUNT;

        INSERT INTO stg.staffs (staff_id, first_name, last_name, full_name, email, phone, is_active, store_id, manager_id, loaded_at)
        SELECT staff_id, LTRIM(RTRIM(first_name)), LTRIM(RTRIM(last_name)),
               CONCAT(LTRIM(RTRIM(first_name)), ' ', LTRIM(RTRIM(last_name))),
               LOWER(LTRIM(RTRIM(email))), NULLIF(LTRIM(RTRIM(phone)), ''),
               CAST(active AS BIT), store_id, manager_id, @loaded_at
        FROM BikeStores.sales.staffs;
        SET @rows_loaded += @@ROWCOUNT;

        INSERT INTO stg.categories (category_id, category_name, loaded_at)
        SELECT category_id, LTRIM(RTRIM(category_name)), @loaded_at
        FROM BikeStores.production.categories;
        SET @rows_loaded += @@ROWCOUNT;

        INSERT INTO stg.brands (brand_id, brand_name, loaded_at)
        SELECT brand_id, LTRIM(RTRIM(brand_name)), @loaded_at
        FROM BikeStores.production.brands;
        SET @rows_loaded += @@ROWCOUNT;

        INSERT INTO stg.products (product_id, product_name, brand_id, category_id, model_year, current_list_price, loaded_at)
        SELECT product_id, LTRIM(RTRIM(product_name)), brand_id, category_id, model_year, list_price, @loaded_at
        FROM BikeStores.production.products;
        SET @rows_loaded += @@ROWCOUNT;

        INSERT INTO stg.orders (
            order_id, customer_id, order_status, order_status_name, order_date,
            required_date, shipped_date, store_id, staff_id, is_completed,
            is_shipped_on_time, loaded_at
        )
        SELECT
            order_id, customer_id, order_status,
            CASE order_status WHEN 1 THEN 'Pending' WHEN 2 THEN 'Processing'
                              WHEN 3 THEN 'Rejected' WHEN 4 THEN 'Completed' END,
            order_date, required_date, shipped_date, store_id, staff_id,
            CAST(CASE WHEN order_status = 4 THEN 1 ELSE 0 END AS BIT),
            CASE WHEN shipped_date IS NULL THEN NULL
                 WHEN shipped_date <= required_date THEN CAST(1 AS BIT)
                 ELSE CAST(0 AS BIT) END,
            @loaded_at
        FROM BikeStores.sales.orders;
        SET @rows_loaded += @@ROWCOUNT;

        INSERT INTO stg.order_items (
            order_id, item_id, product_id, quantity, transaction_list_price,
            discount_rate, gross_amount, discount_amount, net_amount, loaded_at
        )
        SELECT
            order_id, item_id, product_id, quantity, list_price, discount,
            CAST(quantity * list_price AS DECIMAL(18,4)),
            CAST(quantity * list_price * discount AS DECIMAL(18,4)),
            CAST(quantity * list_price * (1 - discount) AS DECIMAL(18,4)),
            @loaded_at
        FROM BikeStores.sales.order_items;
        SET @rows_loaded += @@ROWCOUNT;

        INSERT INTO stg.stocks (store_id, product_id, stock_quantity, is_out_of_stock, snapshot_date, loaded_at)
        SELECT store_id, product_id, quantity,
               CAST(CASE WHEN quantity = 0 THEN 1 ELSE 0 END AS BIT),
               CAST(@loaded_at AS DATE), @loaded_at
        FROM BikeStores.production.stocks;
        SET @rows_loaded += @@ROWCOUNT;

        COMMIT TRANSACTION;

        UPDATE metadata.etl_run
        SET ended_at = SYSUTCDATETIME(), run_status = 'SUCCESS', rows_loaded = @rows_loaded
        WHERE run_id = @run_id;

        SELECT @run_id AS run_id, 'SUCCESS' AS run_status, @rows_loaded AS rows_loaded;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;

        UPDATE metadata.etl_run
        SET ended_at = SYSUTCDATETIME(), run_status = 'FAILED', rows_loaded = 0,
            error_number = ERROR_NUMBER(), error_message = ERROR_MESSAGE()
        WHERE run_id = @run_id;

        THROW;
    END CATCH;
END;
GO

EXEC stg.usp_load_bikestores;
GO
