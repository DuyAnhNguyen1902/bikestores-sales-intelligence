/*
Purpose: Establish trusted source totals for later warehouse reconciliation.
Safety: Read-only.
*/

USE BikeStores;
GO

SET NOCOUNT ON;

SELECT
    YEAR(o.order_date) AS order_year,
    COUNT(DISTINCT o.order_id) AS completed_orders,
    COUNT(DISTINCT o.customer_id) AS unique_customers,
    SUM(oi.quantity) AS units_sold,
    CAST(SUM(oi.quantity * oi.list_price) AS DECIMAL(18,2)) AS gross_revenue,
    CAST(SUM(oi.quantity * oi.list_price * oi.discount) AS DECIMAL(18,2)) AS discount_amount,
    CAST(SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS DECIMAL(18,2)) AS net_revenue,
    CAST(
        SUM(oi.quantity * oi.list_price * (1 - oi.discount))
        / NULLIF(COUNT(DISTINCT o.order_id), 0)
        AS DECIMAL(18,2)
    ) AS average_order_value
FROM sales.orders o
JOIN sales.order_items oi ON oi.order_id = o.order_id
WHERE o.order_status = 4
GROUP BY YEAR(o.order_date)
ORDER BY order_year;

SELECT
    COUNT(DISTINCT o.order_id) AS completed_orders,
    COUNT(DISTINCT o.customer_id) AS unique_customers,
    SUM(oi.quantity) AS units_sold,
    CAST(SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS DECIMAL(18,2)) AS net_revenue
FROM sales.orders o
JOIN sales.order_items oi ON oi.order_id = o.order_id
WHERE o.order_status = 4;

