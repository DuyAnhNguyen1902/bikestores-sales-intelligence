/*
Purpose: Validate staging row counts, grains, derived measures and audit status.
Expected: every difference and failed_rows value equals zero.
*/

USE BikeStoresDW;
GO

SET NOCOUNT ON;

SELECT 'customers' AS entity, (SELECT COUNT_BIG(*) FROM BikeStores.sales.customers) AS source_rows,
       (SELECT COUNT_BIG(*) FROM stg.customers) AS staging_rows,
       (SELECT COUNT_BIG(*) FROM BikeStores.sales.customers) - (SELECT COUNT_BIG(*) FROM stg.customers) AS row_difference
UNION ALL SELECT 'orders', (SELECT COUNT_BIG(*) FROM BikeStores.sales.orders), (SELECT COUNT_BIG(*) FROM stg.orders),
       (SELECT COUNT_BIG(*) FROM BikeStores.sales.orders) - (SELECT COUNT_BIG(*) FROM stg.orders)
UNION ALL SELECT 'order_items', (SELECT COUNT_BIG(*) FROM BikeStores.sales.order_items), (SELECT COUNT_BIG(*) FROM stg.order_items),
       (SELECT COUNT_BIG(*) FROM BikeStores.sales.order_items) - (SELECT COUNT_BIG(*) FROM stg.order_items)
UNION ALL SELECT 'stores', (SELECT COUNT_BIG(*) FROM BikeStores.sales.stores), (SELECT COUNT_BIG(*) FROM stg.stores),
       (SELECT COUNT_BIG(*) FROM BikeStores.sales.stores) - (SELECT COUNT_BIG(*) FROM stg.stores)
UNION ALL SELECT 'staffs', (SELECT COUNT_BIG(*) FROM BikeStores.sales.staffs), (SELECT COUNT_BIG(*) FROM stg.staffs),
       (SELECT COUNT_BIG(*) FROM BikeStores.sales.staffs) - (SELECT COUNT_BIG(*) FROM stg.staffs)
UNION ALL SELECT 'products', (SELECT COUNT_BIG(*) FROM BikeStores.production.products), (SELECT COUNT_BIG(*) FROM stg.products),
       (SELECT COUNT_BIG(*) FROM BikeStores.production.products) - (SELECT COUNT_BIG(*) FROM stg.products)
UNION ALL SELECT 'categories', (SELECT COUNT_BIG(*) FROM BikeStores.production.categories), (SELECT COUNT_BIG(*) FROM stg.categories),
       (SELECT COUNT_BIG(*) FROM BikeStores.production.categories) - (SELECT COUNT_BIG(*) FROM stg.categories)
UNION ALL SELECT 'brands', (SELECT COUNT_BIG(*) FROM BikeStores.production.brands), (SELECT COUNT_BIG(*) FROM stg.brands),
       (SELECT COUNT_BIG(*) FROM BikeStores.production.brands) - (SELECT COUNT_BIG(*) FROM stg.brands)
UNION ALL SELECT 'stocks', (SELECT COUNT_BIG(*) FROM BikeStores.production.stocks), (SELECT COUNT_BIG(*) FROM stg.stocks),
       (SELECT COUNT_BIG(*) FROM BikeStores.production.stocks) - (SELECT COUNT_BIG(*) FROM stg.stocks);

SELECT 'invalid_status_mapping' AS check_name, COUNT_BIG(*) AS failed_rows
FROM stg.orders
WHERE order_status_name IS NULL
UNION ALL
SELECT 'invalid_completed_flag', COUNT_BIG(*)
FROM stg.orders
WHERE is_completed <> CASE WHEN order_status = 4 THEN 1 ELSE 0 END
UNION ALL
SELECT 'invalid_net_amount', COUNT_BIG(*)
FROM stg.order_items
WHERE ABS(net_amount - CAST(quantity * transaction_list_price * (1 - discount_rate) AS DECIMAL(18,4))) > 0.0001
UNION ALL
SELECT 'invalid_out_of_stock_flag', COUNT_BIG(*)
FROM stg.stocks
WHERE is_out_of_stock <> CASE WHEN stock_quantity = 0 THEN 1 ELSE 0 END;

SELECT
    CAST(SUM(CASE WHEN o.order_status = 4 THEN oi.quantity * oi.list_price * (1 - oi.discount) END) AS DECIMAL(18,4)) AS source_net_revenue,
    CAST(SUM(CASE WHEN so.is_completed = 1 THEN si.net_amount END) AS DECIMAL(18,4)) AS staging_net_revenue,
    CAST(
        SUM(CASE WHEN o.order_status = 4 THEN oi.quantity * oi.list_price * (1 - oi.discount) END)
        - SUM(CASE WHEN so.is_completed = 1 THEN si.net_amount END)
        AS DECIMAL(18,4)
    ) AS revenue_difference
FROM BikeStores.sales.orders o
JOIN BikeStores.sales.order_items oi ON oi.order_id = o.order_id
JOIN stg.orders so ON so.order_id = o.order_id
JOIN stg.order_items si ON si.order_id = oi.order_id AND si.item_id = oi.item_id;

SELECT TOP (10)
    run_id, pipeline_name, started_at, ended_at, run_status, rows_loaded,
    error_number, error_message
FROM metadata.etl_run
ORDER BY run_id DESC;
