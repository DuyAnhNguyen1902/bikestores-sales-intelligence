/*
Purpose: Load Type 1 dimensions, full-refresh sales fact and daily inventory snapshots.
Audit: Writes SUCCESS/FAILED status to metadata.etl_run.
*/

USE BikeStoresDW;
GO

IF OBJECT_ID('stg.order_items', 'U') IS NULL
    THROW 50101, 'Validated staging tables are required before loading the warehouse.', 1;

IF OBJECT_ID('dw.fact_sales', 'U') IS NULL
    THROW 50102, 'Warehouse tables do not exist. Run 00_create_star_schema.sql first.', 1;
GO

CREATE OR ALTER PROCEDURE dw.usp_load_bikestores
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @run_id BIGINT;
    DECLARE @rows_loaded BIGINT = 0;
    DECLARE @loaded_at DATETIME2(3) = SYSUTCDATETIME();
    DECLARE @min_date DATE = (SELECT MIN(order_date) FROM stg.orders);
    DECLARE @max_source_date DATE = (
        SELECT MAX(d)
        FROM (SELECT MAX(order_date) AS d FROM stg.orders
              UNION ALL SELECT MAX(snapshot_date) FROM stg.stocks) x
    );
    DECLARE @max_date DATE = DATEFROMPARTS(YEAR(@max_source_date), 12, 31);

    INSERT INTO metadata.etl_run (pipeline_name, started_at, run_status)
    VALUES ('dw.usp_load_bikestores', @loaded_at, 'RUNNING');
    SET @run_id = SCOPE_IDENTITY();

    BEGIN TRY
        BEGIN TRANSACTION;

        IF NOT EXISTS (SELECT 1 FROM dw.dim_date WHERE date_key = 0)
        BEGIN
            INSERT INTO dw.dim_date (
                date_key, full_date, calendar_year, calendar_quarter, month_number,
                month_name, year_month, day_of_month, day_of_week, day_name,
                is_weekend, loaded_at
            ) VALUES (0, NULL, 0, 0, 0, 'Unknown', 'Unknown', 0, 0, 'Unknown', 0, @loaded_at);
            SET @rows_loaded += @@ROWCOUNT;
        END;

        ;WITH dates AS (
            SELECT @min_date AS full_date
            UNION ALL
            SELECT DATEADD(DAY, 1, full_date)
            FROM dates
            WHERE full_date < @max_date
        )
        INSERT INTO dw.dim_date (
            date_key, full_date, calendar_year, calendar_quarter, month_number,
            month_name, year_month, day_of_month, day_of_week, day_name,
            is_weekend, loaded_at
        )
        SELECT
            CONVERT(INT, CONVERT(CHAR(8), d.full_date, 112)), d.full_date,
            YEAR(d.full_date), DATEPART(QUARTER, d.full_date), MONTH(d.full_date),
            CHOOSE(MONTH(d.full_date), 'January', 'February', 'March', 'April', 'May', 'June',
                   'July', 'August', 'September', 'October', 'November', 'December'),
            CONVERT(CHAR(7), d.full_date, 126), DAY(d.full_date),
            (DATEDIFF(DAY, '19000101', d.full_date) % 7) + 1,
            CHOOSE((DATEDIFF(DAY, '19000101', d.full_date) % 7) + 1,
                   'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'),
            CAST(CASE WHEN (DATEDIFF(DAY, '19000101', d.full_date) % 7) + 1 IN (6,7) THEN 1 ELSE 0 END AS BIT),
            @loaded_at
        FROM dates d
        WHERE NOT EXISTS (SELECT 1 FROM dw.dim_date dd WHERE dd.full_date = d.full_date)
        OPTION (MAXRECURSION 0);
        SET @rows_loaded += @@ROWCOUNT;

        UPDATE d SET
            d.full_name = s.full_name, d.phone = s.phone,
            d.has_phone = CAST(CASE WHEN s.phone IS NULL THEN 0 ELSE 1 END AS BIT),
            d.email = s.email, d.street = s.street, d.city = s.city,
            d.state = s.state, d.zip_code = s.zip_code, d.updated_at = @loaded_at
        FROM dw.dim_customer d JOIN stg.customers s ON s.customer_id = d.customer_id;
        SET @rows_loaded += @@ROWCOUNT;

        INSERT INTO dw.dim_customer (customer_id, full_name, phone, has_phone, email, street, city, state, zip_code, created_at, updated_at)
        SELECT s.customer_id, s.full_name, s.phone, CAST(CASE WHEN s.phone IS NULL THEN 0 ELSE 1 END AS BIT),
               s.email, s.street, s.city, s.state, s.zip_code, @loaded_at, @loaded_at
        FROM stg.customers s
        WHERE NOT EXISTS (SELECT 1 FROM dw.dim_customer d WHERE d.customer_id = s.customer_id);
        SET @rows_loaded += @@ROWCOUNT;

        UPDATE d SET d.store_name=s.store_name, d.phone=s.phone, d.email=s.email,
            d.street=s.street, d.city=s.city, d.state=s.state, d.zip_code=s.zip_code, d.updated_at=@loaded_at
        FROM dw.dim_store d JOIN stg.stores s ON s.store_id=d.store_id;
        SET @rows_loaded += @@ROWCOUNT;

        INSERT INTO dw.dim_store (store_id, store_name, phone, email, street, city, state, zip_code, created_at, updated_at)
        SELECT s.store_id,s.store_name,s.phone,s.email,s.street,s.city,s.state,s.zip_code,@loaded_at,@loaded_at
        FROM stg.stores s WHERE NOT EXISTS (SELECT 1 FROM dw.dim_store d WHERE d.store_id=s.store_id);
        SET @rows_loaded += @@ROWCOUNT;

        UPDATE d SET d.product_name=s.product_name,d.brand_id=s.brand_id,d.brand_name=b.brand_name,
            d.category_id=s.category_id,d.category_name=c.category_name,d.model_year=s.model_year,
            d.current_list_price=s.current_list_price,d.updated_at=@loaded_at
        FROM dw.dim_product d JOIN stg.products s ON s.product_id=d.product_id
        JOIN stg.brands b ON b.brand_id=s.brand_id JOIN stg.categories c ON c.category_id=s.category_id;
        SET @rows_loaded += @@ROWCOUNT;

        INSERT INTO dw.dim_product (product_id,product_name,brand_id,brand_name,category_id,category_name,model_year,current_list_price,created_at,updated_at)
        SELECT s.product_id,s.product_name,s.brand_id,b.brand_name,s.category_id,c.category_name,s.model_year,s.current_list_price,@loaded_at,@loaded_at
        FROM stg.products s JOIN stg.brands b ON b.brand_id=s.brand_id JOIN stg.categories c ON c.category_id=s.category_id
        WHERE NOT EXISTS (SELECT 1 FROM dw.dim_product d WHERE d.product_id=s.product_id);
        SET @rows_loaded += @@ROWCOUNT;

        UPDATE d SET d.full_name=s.full_name,d.email=s.email,d.phone=s.phone,d.is_active=s.is_active,
            d.store_id=s.store_id,d.store_name=st.store_name,d.manager_id=s.manager_id,
            d.manager_name=m.full_name,d.updated_at=@loaded_at
        FROM dw.dim_staff d JOIN stg.staffs s ON s.staff_id=d.staff_id
        JOIN stg.stores st ON st.store_id=s.store_id LEFT JOIN stg.staffs m ON m.staff_id=s.manager_id;
        SET @rows_loaded += @@ROWCOUNT;

        INSERT INTO dw.dim_staff (staff_id,full_name,email,phone,is_active,store_id,store_name,manager_id,manager_name,created_at,updated_at)
        SELECT s.staff_id,s.full_name,s.email,s.phone,s.is_active,s.store_id,st.store_name,s.manager_id,m.full_name,@loaded_at,@loaded_at
        FROM stg.staffs s JOIN stg.stores st ON st.store_id=s.store_id LEFT JOIN stg.staffs m ON m.staff_id=s.manager_id
        WHERE NOT EXISTS (SELECT 1 FROM dw.dim_staff d WHERE d.staff_id=s.staff_id);
        SET @rows_loaded += @@ROWCOUNT;

        TRUNCATE TABLE dw.fact_sales;

        INSERT INTO dw.fact_sales (
            order_id,item_id,order_date_key,required_date_key,shipped_date_key,
            customer_key,product_key,store_key,staff_key,order_status,order_status_name,
            is_completed,is_shipped_on_time,quantity,transaction_list_price,
            discount_rate,gross_amount,discount_amount,net_amount,loaded_at
        )
        SELECT o.order_id,oi.item_id,od.date_key,rd.date_key,COALESCE(sd.date_key,0),
            dc.customer_key,dp.product_key,ds.store_key,dst.staff_key,o.order_status,o.order_status_name,
            o.is_completed,o.is_shipped_on_time,oi.quantity,oi.transaction_list_price,
            oi.discount_rate,oi.gross_amount,oi.discount_amount,oi.net_amount,@loaded_at
        FROM stg.orders o JOIN stg.order_items oi ON oi.order_id=o.order_id
        JOIN dw.dim_date od ON od.full_date=o.order_date JOIN dw.dim_date rd ON rd.full_date=o.required_date
        LEFT JOIN dw.dim_date sd ON sd.full_date=o.shipped_date
        JOIN dw.dim_customer dc ON dc.customer_id=o.customer_id
        JOIN dw.dim_product dp ON dp.product_id=oi.product_id
        JOIN dw.dim_store ds ON ds.store_id=o.store_id JOIN dw.dim_staff dst ON dst.staff_id=o.staff_id;
        SET @rows_loaded += @@ROWCOUNT;

        UPDATE f SET f.stock_quantity=s.stock_quantity,f.is_out_of_stock=s.is_out_of_stock,f.loaded_at=@loaded_at
        FROM dw.fact_inventory_snapshot f JOIN stg.stocks s
          ON f.snapshot_date_key=CONVERT(INT,CONVERT(CHAR(8),s.snapshot_date,112))
        JOIN dw.dim_store ds ON ds.store_key=f.store_key AND ds.store_id=s.store_id
        JOIN dw.dim_product dp ON dp.product_key=f.product_key AND dp.product_id=s.product_id;
        SET @rows_loaded += @@ROWCOUNT;

        INSERT INTO dw.fact_inventory_snapshot (snapshot_date_key,store_key,product_key,stock_quantity,is_out_of_stock,loaded_at)
        SELECT dd.date_key,ds.store_key,dp.product_key,s.stock_quantity,s.is_out_of_stock,@loaded_at
        FROM stg.stocks s JOIN dw.dim_date dd ON dd.full_date=s.snapshot_date
        JOIN dw.dim_store ds ON ds.store_id=s.store_id JOIN dw.dim_product dp ON dp.product_id=s.product_id
        WHERE NOT EXISTS (
            SELECT 1 FROM dw.fact_inventory_snapshot f
            WHERE f.snapshot_date_key=dd.date_key AND f.store_key=ds.store_key AND f.product_key=dp.product_key
        );
        SET @rows_loaded += @@ROWCOUNT;

        COMMIT TRANSACTION;

        UPDATE metadata.etl_run SET ended_at=SYSUTCDATETIME(),run_status='SUCCESS',rows_loaded=@rows_loaded
        WHERE run_id=@run_id;
        SELECT @run_id AS run_id,'SUCCESS' AS run_status,@rows_loaded AS rows_affected;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        UPDATE metadata.etl_run SET ended_at=SYSUTCDATETIME(),run_status='FAILED',rows_loaded=0,
            error_number=ERROR_NUMBER(),error_message=ERROR_MESSAGE() WHERE run_id=@run_id;
        THROW;
    END CATCH;
END;
GO

EXEC dw.usp_load_bikestores;
GO
