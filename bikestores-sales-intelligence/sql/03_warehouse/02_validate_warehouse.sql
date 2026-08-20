/*
Purpose: Validate warehouse dimensions, fact grains, counts and financial reconciliation.
Expected: all differences and failed_rows values equal zero.
*/

USE BikeStoresDW;
GO

SET NOCOUNT ON;

SELECT 'dim_customer' AS entity, (SELECT COUNT_BIG(*) FROM stg.customers) AS expected_rows,
       (SELECT COUNT_BIG(*) FROM dw.dim_customer) AS actual_rows,
       (SELECT COUNT_BIG(*) FROM stg.customers)-(SELECT COUNT_BIG(*) FROM dw.dim_customer) AS row_difference
UNION ALL SELECT 'dim_product',(SELECT COUNT_BIG(*) FROM stg.products),(SELECT COUNT_BIG(*) FROM dw.dim_product),
       (SELECT COUNT_BIG(*) FROM stg.products)-(SELECT COUNT_BIG(*) FROM dw.dim_product)
UNION ALL SELECT 'dim_store',(SELECT COUNT_BIG(*) FROM stg.stores),(SELECT COUNT_BIG(*) FROM dw.dim_store),
       (SELECT COUNT_BIG(*) FROM stg.stores)-(SELECT COUNT_BIG(*) FROM dw.dim_store)
UNION ALL SELECT 'dim_staff',(SELECT COUNT_BIG(*) FROM stg.staffs),(SELECT COUNT_BIG(*) FROM dw.dim_staff),
       (SELECT COUNT_BIG(*) FROM stg.staffs)-(SELECT COUNT_BIG(*) FROM dw.dim_staff)
UNION ALL SELECT 'fact_sales',(SELECT COUNT_BIG(*) FROM stg.order_items),(SELECT COUNT_BIG(*) FROM dw.fact_sales),
       (SELECT COUNT_BIG(*) FROM stg.order_items)-(SELECT COUNT_BIG(*) FROM dw.fact_sales);

SELECT 'duplicate_fact_sales_grain' AS check_name, COUNT_BIG(*) AS failed_rows
FROM (SELECT order_id,item_id FROM dw.fact_sales GROUP BY order_id,item_id HAVING COUNT(*)>1) d
UNION ALL
SELECT 'invalid_unknown_shipped_date',COUNT_BIG(*) FROM dw.fact_sales
WHERE shipped_date_key=0 AND is_shipped_on_time IS NOT NULL
UNION ALL
SELECT 'invalid_completed_filter',COUNT_BIG(*) FROM dw.fact_sales
WHERE is_completed<>CASE WHEN order_status=4 THEN 1 ELSE 0 END;

SELECT
    CAST(SUM(CASE WHEN s.is_completed=1 THEN oi.net_amount END) AS DECIMAL(18,4)) AS staging_net_revenue,
    CAST(SUM(CASE WHEN f.is_completed=1 THEN f.net_amount END) AS DECIMAL(18,4)) AS warehouse_net_revenue,
    CAST(SUM(CASE WHEN s.is_completed=1 THEN oi.net_amount END)-SUM(CASE WHEN f.is_completed=1 THEN f.net_amount END) AS DECIMAL(18,4)) AS revenue_difference
FROM stg.orders s JOIN stg.order_items oi ON oi.order_id=s.order_id
JOIN dw.fact_sales f ON f.order_id=oi.order_id AND f.item_id=oi.item_id;

DECLARE @latest_snapshot_key INT=(SELECT MAX(snapshot_date_key) FROM dw.fact_inventory_snapshot);
SELECT @latest_snapshot_key AS latest_snapshot_date_key,
       (SELECT COUNT_BIG(*) FROM stg.stocks) AS expected_snapshot_rows,
       COUNT_BIG(*) AS actual_snapshot_rows,
       (SELECT COUNT_BIG(*) FROM stg.stocks)-COUNT_BIG(*) AS row_difference
FROM dw.fact_inventory_snapshot WHERE snapshot_date_key=@latest_snapshot_key;

SELECT TOP (10) run_id,pipeline_name,started_at,ended_at,run_status,rows_loaded,error_number,error_message
FROM metadata.etl_run WHERE pipeline_name='dw.usp_load_bikestores' ORDER BY run_id DESC;
