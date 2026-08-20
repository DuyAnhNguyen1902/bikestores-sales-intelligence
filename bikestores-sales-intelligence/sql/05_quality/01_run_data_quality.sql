/*
Purpose: Execute and persist cross-layer data-quality checks.
Usage after creating the procedure:
    EXEC metadata.usp_run_data_quality @fail_on_error = 0; -- development/inspection
    EXEC metadata.usp_run_data_quality @fail_on_error = 1; -- production gate

Note: metadata.etl_run.rows_loaded stores the number of checks executed for this
quality pipeline, not a number of business rows loaded.
*/

USE BikeStoresDW;
GO

CREATE OR ALTER PROCEDURE metadata.usp_run_data_quality
    @fail_on_error BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @run_id BIGINT;
    DECLARE @checks_executed BIGINT = 0;
    DECLARE @failed_error_checks INT = 0;

    INSERT metadata.etl_run (pipeline_name, started_at, run_status, rows_loaded)
    VALUES ('metadata.usp_run_data_quality', SYSUTCDATETIME(), 'RUNNING', 0);

    SET @run_id = SCOPE_IDENTITY();

    CREATE TABLE #dq_result (
        data_layer VARCHAR(20) NOT NULL,
        check_name VARCHAR(150) NOT NULL,
        severity VARCHAR(10) NOT NULL,
        expected_value DECIMAL(38,4) NULL,
        actual_value DECIMAL(38,4) NULL,
        difference_value DECIMAL(38,4) NULL,
        threshold_value DECIMAL(38,4) NOT NULL,
        failed_rows BIGINT NOT NULL,
        check_status VARCHAR(10) NOT NULL,
        check_message NVARCHAR(1000) NULL
    );

    BEGIN TRY
        IF DB_ID('BikeStores') IS NULL
            THROW 50410, 'Source database BikeStores does not exist.', 1;

        IF OBJECT_ID('metadata.data_quality_result', 'U') IS NULL
            THROW 50411, 'Run sql/05_quality/00_create_quality_framework.sql first.', 1;

        /* Staging completeness: source and staging row counts must match. */
        ;WITH counts AS (
            SELECT 'stg_customers_row_count' check_name,
                (SELECT COUNT_BIG(*) FROM BikeStores.sales.customers) expected_value,
                (SELECT COUNT_BIG(*) FROM stg.customers) actual_value
            UNION ALL SELECT 'stg_orders_row_count',
                (SELECT COUNT_BIG(*) FROM BikeStores.sales.orders),
                (SELECT COUNT_BIG(*) FROM stg.orders)
            UNION ALL SELECT 'stg_order_items_row_count',
                (SELECT COUNT_BIG(*) FROM BikeStores.sales.order_items),
                (SELECT COUNT_BIG(*) FROM stg.order_items)
            UNION ALL SELECT 'stg_stores_row_count',
                (SELECT COUNT_BIG(*) FROM BikeStores.sales.stores),
                (SELECT COUNT_BIG(*) FROM stg.stores)
            UNION ALL SELECT 'stg_staffs_row_count',
                (SELECT COUNT_BIG(*) FROM BikeStores.sales.staffs),
                (SELECT COUNT_BIG(*) FROM stg.staffs)
            UNION ALL SELECT 'stg_products_row_count',
                (SELECT COUNT_BIG(*) FROM BikeStores.production.products),
                (SELECT COUNT_BIG(*) FROM stg.products)
            UNION ALL SELECT 'stg_categories_row_count',
                (SELECT COUNT_BIG(*) FROM BikeStores.production.categories),
                (SELECT COUNT_BIG(*) FROM stg.categories)
            UNION ALL SELECT 'stg_brands_row_count',
                (SELECT COUNT_BIG(*) FROM BikeStores.production.brands),
                (SELECT COUNT_BIG(*) FROM stg.brands)
            UNION ALL SELECT 'stg_stocks_row_count',
                (SELECT COUNT_BIG(*) FROM BikeStores.production.stocks),
                (SELECT COUNT_BIG(*) FROM stg.stocks)
        )
        INSERT #dq_result
        SELECT 'STAGING', check_name, 'ERROR', expected_value, actual_value,
            expected_value - actual_value, 0,
            CONVERT(BIGINT, ABS(expected_value - actual_value)),
            CASE WHEN expected_value = actual_value THEN 'PASS' ELSE 'FAIL' END,
            N'Source and staging row counts must match.'
        FROM counts;

        INSERT #dq_result
        SELECT 'STAGING', 'stg_invalid_status_mapping', 'ERROR', 0, COUNT_BIG(*),
            COUNT_BIG(*), 0, COUNT_BIG(*),
            CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'FAIL' END,
            N'Every order status must map to a governed status name.'
        FROM stg.orders WHERE order_status_name IS NULL
        UNION ALL
        SELECT 'STAGING', 'stg_invalid_completed_flag', 'ERROR', 0, COUNT_BIG(*),
            COUNT_BIG(*), 0, COUNT_BIG(*),
            CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'FAIL' END,
            N'is_completed must equal 1 only for order_status = 4.'
        FROM stg.orders WHERE is_completed <> CASE WHEN order_status = 4 THEN 1 ELSE 0 END
        UNION ALL
        SELECT 'STAGING', 'stg_invalid_net_amount', 'ERROR', 0, COUNT_BIG(*),
            COUNT_BIG(*), 0, COUNT_BIG(*),
            CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'FAIL' END,
            N'Net amount must equal quantity * price * (1 - discount).'
        FROM stg.order_items
        WHERE ABS(net_amount - CAST(quantity * transaction_list_price * (1 - discount_rate) AS DECIMAL(18,4))) > 0.0001
        UNION ALL
        SELECT 'STAGING', 'stg_invalid_out_of_stock_flag', 'ERROR', 0, COUNT_BIG(*),
            COUNT_BIG(*), 0, COUNT_BIG(*),
            CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'FAIL' END,
            N'is_out_of_stock must equal 1 when stock quantity is zero.'
        FROM stg.stocks WHERE is_out_of_stock <> CASE WHEN stock_quantity = 0 THEN 1 ELSE 0 END;

        DECLARE @source_revenue DECIMAL(38,4) = (
            SELECT CAST(SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS DECIMAL(38,4))
            FROM BikeStores.sales.orders o
            JOIN BikeStores.sales.order_items oi ON oi.order_id = o.order_id
            WHERE o.order_status = 4
        );
        DECLARE @staging_revenue DECIMAL(38,4) = (
            SELECT CAST(SUM(oi.net_amount) AS DECIMAL(38,4))
            FROM stg.orders o JOIN stg.order_items oi ON oi.order_id = o.order_id
            WHERE o.is_completed = 1
        );

        INSERT #dq_result VALUES (
            'STAGING', 'stg_net_revenue_reconciliation', 'ERROR',
            @source_revenue, @staging_revenue, @source_revenue - @staging_revenue,
            0.0001, CASE WHEN ABS(@source_revenue - @staging_revenue) > 0.0001 THEN 1 ELSE 0 END,
            CASE WHEN ABS(@source_revenue - @staging_revenue) <= 0.0001 THEN 'PASS' ELSE 'FAIL' END,
            N'Completed-order revenue must reconcile from source to staging.'
        );

        /* Warehouse completeness and conformance. */
        ;WITH counts AS (
            SELECT 'dw_dim_customer_row_count' check_name,
                (SELECT COUNT_BIG(*) FROM stg.customers) expected_value,
                (SELECT COUNT_BIG(*) FROM dw.dim_customer) actual_value
            UNION ALL SELECT 'dw_dim_product_row_count',
                (SELECT COUNT_BIG(*) FROM stg.products), (SELECT COUNT_BIG(*) FROM dw.dim_product)
            UNION ALL SELECT 'dw_dim_store_row_count',
                (SELECT COUNT_BIG(*) FROM stg.stores), (SELECT COUNT_BIG(*) FROM dw.dim_store)
            UNION ALL SELECT 'dw_dim_staff_row_count',
                (SELECT COUNT_BIG(*) FROM stg.staffs), (SELECT COUNT_BIG(*) FROM dw.dim_staff)
            UNION ALL SELECT 'dw_fact_sales_row_count',
                (SELECT COUNT_BIG(*) FROM stg.order_items), (SELECT COUNT_BIG(*) FROM dw.fact_sales)
        )
        INSERT #dq_result
        SELECT 'WAREHOUSE', check_name, 'ERROR', expected_value, actual_value,
            expected_value - actual_value, 0,
            CONVERT(BIGINT, ABS(expected_value - actual_value)),
            CASE WHEN expected_value = actual_value THEN 'PASS' ELSE 'FAIL' END,
            N'Staging and warehouse row counts must match at the declared grain.'
        FROM counts;

        INSERT #dq_result
        SELECT 'WAREHOUSE', 'dw_duplicate_fact_sales_grain', 'ERROR', 0, COUNT_BIG(*),
            COUNT_BIG(*), 0, COUNT_BIG(*),
            CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'FAIL' END,
            N'fact_sales grain is one row per order_id and item_id.'
        FROM (SELECT order_id, item_id FROM dw.fact_sales GROUP BY order_id, item_id HAVING COUNT(*) > 1) d
        UNION ALL
        SELECT 'WAREHOUSE', 'dw_invalid_unknown_shipped_date', 'ERROR', 0, COUNT_BIG(*),
            COUNT_BIG(*), 0, COUNT_BIG(*),
            CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'FAIL' END,
            N'Unknown shipped dates cannot have an on-time shipping flag.'
        FROM dw.fact_sales WHERE shipped_date_key = 0 AND is_shipped_on_time IS NOT NULL
        UNION ALL
        SELECT 'WAREHOUSE', 'dw_invalid_completed_filter', 'ERROR', 0, COUNT_BIG(*),
            COUNT_BIG(*), 0, COUNT_BIG(*),
            CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'FAIL' END,
            N'is_completed must remain consistent with order status.'
        FROM dw.fact_sales WHERE is_completed <> CASE WHEN order_status = 4 THEN 1 ELSE 0 END;

        DECLARE @warehouse_revenue DECIMAL(38,4) = (
            SELECT CAST(SUM(net_amount) AS DECIMAL(38,4)) FROM dw.fact_sales WHERE is_completed = 1
        );

        INSERT #dq_result VALUES (
            'WAREHOUSE', 'dw_net_revenue_reconciliation', 'ERROR',
            @staging_revenue, @warehouse_revenue, @staging_revenue - @warehouse_revenue,
            0.0001, CASE WHEN ABS(@staging_revenue - @warehouse_revenue) > 0.0001 THEN 1 ELSE 0 END,
            CASE WHEN ABS(@staging_revenue - @warehouse_revenue) <= 0.0001 THEN 'PASS' ELSE 'FAIL' END,
            N'Completed-order revenue must reconcile from staging to warehouse.'
        );

        DECLARE @latest_snapshot_key INT = (SELECT MAX(snapshot_date_key) FROM dw.fact_inventory_snapshot);
        DECLARE @expected_inventory_rows BIGINT = (SELECT COUNT_BIG(*) FROM stg.stocks);
        DECLARE @actual_inventory_rows BIGINT = (
            SELECT COUNT_BIG(*) FROM dw.fact_inventory_snapshot WHERE snapshot_date_key = @latest_snapshot_key
        );

        INSERT #dq_result VALUES (
            'WAREHOUSE', 'dw_latest_inventory_snapshot_coverage', 'ERROR',
            @expected_inventory_rows, @actual_inventory_rows,
            @expected_inventory_rows - @actual_inventory_rows, 0,
            ABS(@expected_inventory_rows - @actual_inventory_rows),
            CASE WHEN @expected_inventory_rows = @actual_inventory_rows THEN 'PASS' ELSE 'FAIL' END,
            N'The latest inventory snapshot must cover every store-product stock row.'
        );

        /* Mart grains, reconciliations and analytical fitness. */
        INSERT #dq_result
        SELECT 'MART', 'mart_duplicate_sales_monthly_grain', 'ERROR', 0, COUNT_BIG(*), COUNT_BIG(*), 0, COUNT_BIG(*),
            CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'FAIL' END,
            N'sales_monthly grain must be unique.'
        FROM (SELECT month_start_date_key, store_key, category_id FROM mart.sales_monthly GROUP BY month_start_date_key, store_key, category_id HAVING COUNT(*) > 1) d
        UNION ALL
        SELECT 'MART', 'mart_duplicate_product_monthly_grain', 'ERROR', 0, COUNT_BIG(*), COUNT_BIG(*), 0, COUNT_BIG(*),
            CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'FAIL' END,
            N'product_monthly grain must be unique.'
        FROM (SELECT month_start_date_key, store_key, product_key FROM mart.product_monthly GROUP BY month_start_date_key, store_key, product_key HAVING COUNT(*) > 1) d
        UNION ALL
        SELECT 'MART', 'mart_duplicate_staff_monthly_grain', 'ERROR', 0, COUNT_BIG(*), COUNT_BIG(*), 0, COUNT_BIG(*),
            CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'FAIL' END,
            N'staff_monthly grain must be unique.'
        FROM (SELECT month_start_date_key, store_key, staff_key FROM mart.staff_monthly GROUP BY month_start_date_key, store_key, staff_key HAVING COUNT(*) > 1) d
        UNION ALL
        SELECT 'MART', 'mart_duplicate_customer_rfm_grain', 'ERROR', 0, COUNT_BIG(*), COUNT_BIG(*), 0, COUNT_BIG(*),
            CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'FAIL' END,
            N'customer_rfm grain must be unique.'
        FROM (SELECT analysis_date_key, customer_key FROM mart.customer_rfm GROUP BY analysis_date_key, customer_key HAVING COUNT(*) > 1) d
        UNION ALL
        SELECT 'MART', 'mart_duplicate_inventory_risk_grain', 'ERROR', 0, COUNT_BIG(*), COUNT_BIG(*), 0, COUNT_BIG(*),
            CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'FAIL' END,
            N'inventory_risk grain must be unique.'
        FROM (SELECT snapshot_date_key, store_key, product_key FROM mart.inventory_risk GROUP BY snapshot_date_key, store_key, product_key HAVING COUNT(*) > 1) d;

        DECLARE @mart_revenue DECIMAL(38,4) = (
            SELECT CAST(SUM(net_revenue) AS DECIMAL(38,4)) FROM mart.sales_monthly
        );
        DECLARE @expected_rfm_customers BIGINT = (
            SELECT COUNT(DISTINCT customer_key) FROM dw.fact_sales WHERE is_completed = 1
        );
        DECLARE @actual_rfm_customers BIGINT = (SELECT COUNT_BIG(*) FROM mart.customer_rfm);
        DECLARE @mart_inventory_rows BIGINT = (SELECT COUNT_BIG(*) FROM mart.inventory_risk);
        DECLARE @distinct_frequency_values BIGINT = (SELECT COUNT(DISTINCT frequency_orders) FROM mart.customer_rfm);

        INSERT #dq_result VALUES
        ('MART', 'mart_net_revenue_reconciliation', 'ERROR', @warehouse_revenue, @mart_revenue,
            @warehouse_revenue - @mart_revenue, 0.0001,
            CASE WHEN ABS(@warehouse_revenue - @mart_revenue) > 0.0001 THEN 1 ELSE 0 END,
            CASE WHEN ABS(@warehouse_revenue - @mart_revenue) <= 0.0001 THEN 'PASS' ELSE 'FAIL' END,
            N'Completed-order revenue must reconcile from warehouse to sales mart.'),
        ('MART', 'mart_rfm_customer_coverage', 'ERROR', @expected_rfm_customers, @actual_rfm_customers,
            @expected_rfm_customers - @actual_rfm_customers, 0,
            ABS(@expected_rfm_customers - @actual_rfm_customers),
            CASE WHEN @expected_rfm_customers = @actual_rfm_customers THEN 'PASS' ELSE 'FAIL' END,
            N'RFM mart must contain every customer with a completed order.'),
        ('MART', 'mart_inventory_risk_coverage', 'ERROR', @actual_inventory_rows, @mart_inventory_rows,
            @actual_inventory_rows - @mart_inventory_rows, 0,
            ABS(@actual_inventory_rows - @mart_inventory_rows),
            CASE WHEN @actual_inventory_rows = @mart_inventory_rows THEN 'PASS' ELSE 'FAIL' END,
            N'Inventory risk mart must cover the latest warehouse snapshot.'),
        ('MART', 'mart_rfm_frequency_variation', 'WARN', 2, @distinct_frequency_values,
            @distinct_frequency_values - 2, 1,
            CASE WHEN @distinct_frequency_values <= 1 THEN 1 ELSE 0 END,
            CASE WHEN @distinct_frequency_values > 1 THEN 'PASS' ELSE 'FAIL' END,
            N'Frequency has no variation; do not use F-score as a meaningful customer discriminator.');

        INSERT #dq_result
        SELECT 'MART', 'mart_invalid_inventory_risk_level', 'ERROR', 0, COUNT_BIG(*),
            COUNT_BIG(*), 0, COUNT_BIG(*),
            CASE WHEN COUNT_BIG(*) = 0 THEN 'PASS' ELSE 'FAIL' END,
            N'Inventory risk must use the governed four-level classification.'
        FROM mart.inventory_risk
        WHERE risk_level NOT IN ('Healthy', 'Watch', 'High', 'Critical');

        INSERT metadata.data_quality_result (
            run_id, data_layer, check_name, severity, expected_value, actual_value,
            difference_value, threshold_value, failed_rows, check_status,
            check_message, checked_at
        )
        SELECT @run_id, data_layer, check_name, severity, expected_value, actual_value,
            difference_value, threshold_value, failed_rows, check_status,
            check_message, SYSUTCDATETIME()
        FROM #dq_result;

        SELECT @checks_executed = COUNT_BIG(*) FROM #dq_result;
        SELECT @failed_error_checks = COUNT(*) FROM #dq_result
        WHERE check_status = 'FAIL' AND severity = 'ERROR';

        UPDATE metadata.etl_run
        SET ended_at = SYSUTCDATETIME(),
            run_status = CASE WHEN @failed_error_checks = 0 THEN 'SUCCESS' ELSE 'FAILED' END,
            rows_loaded = @checks_executed,
            error_number = CASE WHEN @failed_error_checks > 0 THEN 50420 END,
            error_message = CASE WHEN @failed_error_checks > 0
                THEN CONCAT(@failed_error_checks, ' blocking data-quality check(s) failed.') END
        WHERE run_id = @run_id;

        SELECT * FROM metadata.vw_data_quality_summary WHERE run_id = @run_id;

        SELECT data_layer, check_name, severity, expected_value, actual_value,
            difference_value, threshold_value, failed_rows, check_status, check_message
        FROM metadata.data_quality_result
        WHERE run_id = @run_id
        ORDER BY CASE check_status WHEN 'FAIL' THEN 0 ELSE 1 END,
                 CASE severity WHEN 'ERROR' THEN 0 ELSE 1 END,
                 data_layer, check_name;

        IF @failed_error_checks > 0 AND @fail_on_error = 1
            THROW 50420, 'One or more blocking data-quality checks failed. Inspect metadata.data_quality_result.', 1;
    END TRY
    BEGIN CATCH
        IF EXISTS (SELECT 1 FROM metadata.etl_run WHERE run_id = @run_id AND run_status = 'RUNNING')
        BEGIN
            UPDATE metadata.etl_run
            SET ended_at = SYSUTCDATETIME(), run_status = 'FAILED',
                rows_loaded = @checks_executed,
                error_number = ERROR_NUMBER(), error_message = ERROR_MESSAGE()
            WHERE run_id = @run_id;
        END;
        THROW;
    END CATCH;
END;
GO

-- First execution is non-blocking so the result set can be inspected in SSMS.
EXEC metadata.usp_run_data_quality @fail_on_error = 0;
GO
