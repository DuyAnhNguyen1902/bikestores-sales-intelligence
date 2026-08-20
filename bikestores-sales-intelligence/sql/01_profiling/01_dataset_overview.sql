/*
Purpose: Inspect BikeStores source size, date coverage and order status distribution.
Safety: Read-only.
Target: Microsoft SQL Server.
*/

USE BikeStores;
GO

SET NOCOUNT ON;

SELECT 'sales.customers' AS table_name, COUNT_BIG(*) AS row_count FROM sales.customers
UNION ALL
SELECT 'sales.orders', COUNT_BIG(*) FROM sales.orders
UNION ALL
SELECT 'sales.order_items', COUNT_BIG(*) FROM sales.order_items
UNION ALL
SELECT 'sales.stores', COUNT_BIG(*) FROM sales.stores
UNION ALL
SELECT 'sales.staffs', COUNT_BIG(*) FROM sales.staffs
UNION ALL
SELECT 'production.products', COUNT_BIG(*) FROM production.products
UNION ALL
SELECT 'production.categories', COUNT_BIG(*) FROM production.categories
UNION ALL
SELECT 'production.brands', COUNT_BIG(*) FROM production.brands
UNION ALL
SELECT 'production.stocks', COUNT_BIG(*) FROM production.stocks
ORDER BY table_name;

SELECT
    MIN(order_date) AS min_order_date,
    MAX(order_date) AS max_order_date,
    COUNT_BIG(*) AS total_orders,
    COUNT(DISTINCT customer_id) AS customers_with_orders
FROM sales.orders;

SELECT
    order_status,
    CASE order_status
        WHEN 1 THEN 'Pending'
        WHEN 2 THEN 'Processing'
        WHEN 3 THEN 'Rejected'
        WHEN 4 THEN 'Completed'
        ELSE 'Unknown'
    END AS status_name,
    COUNT_BIG(*) AS total_orders,
    CAST(100.0 * COUNT_BIG(*) / SUM(COUNT_BIG(*)) OVER () AS DECIMAL(6,2)) AS percentage_of_orders
FROM sales.orders
GROUP BY order_status
ORDER BY order_status;

SELECT
    YEAR(order_date) AS order_year,
    COUNT_BIG(*) AS total_orders,
    COUNT(DISTINCT customer_id) AS unique_customers
FROM sales.orders
GROUP BY YEAR(order_date)
ORDER BY order_year;

