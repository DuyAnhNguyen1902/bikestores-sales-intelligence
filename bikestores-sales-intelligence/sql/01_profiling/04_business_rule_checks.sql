/*
Purpose: Detect values that violate documented BikeStores business rules.
Safety: Read-only.
Expected result: Review every non-zero check before designing transformations.
*/

USE BikeStores;
GO

SET NOCOUNT ON;

SELECT 'invalid_order_status' AS check_name, COUNT_BIG(*) AS failed_rows
FROM sales.orders
WHERE order_status NOT IN (1, 2, 3, 4) OR order_status IS NULL
UNION ALL
SELECT 'required_date_before_order_date', COUNT_BIG(*)
FROM sales.orders
WHERE required_date < order_date
UNION ALL
SELECT 'shipped_date_before_order_date', COUNT_BIG(*)
FROM sales.orders
WHERE shipped_date < order_date
UNION ALL
SELECT 'completed_order_without_shipped_date', COUNT_BIG(*)
FROM sales.orders
WHERE order_status = 4 AND shipped_date IS NULL
UNION ALL
SELECT 'non_positive_order_item_quantity', COUNT_BIG(*)
FROM sales.order_items
WHERE quantity <= 0 OR quantity IS NULL
UNION ALL
SELECT 'negative_order_item_price', COUNT_BIG(*)
FROM sales.order_items
WHERE list_price < 0 OR list_price IS NULL
UNION ALL
SELECT 'invalid_discount_rate', COUNT_BIG(*)
FROM sales.order_items
WHERE discount < 0 OR discount > 1 OR discount IS NULL
UNION ALL
SELECT 'negative_product_price', COUNT_BIG(*)
FROM production.products
WHERE list_price < 0 OR list_price IS NULL
UNION ALL
SELECT 'negative_stock_quantity', COUNT_BIG(*)
FROM production.stocks
WHERE quantity < 0 OR quantity IS NULL
UNION ALL
SELECT 'order_staff_store_mismatch', COUNT_BIG(*)
FROM sales.orders o
JOIN sales.staffs s ON s.staff_id = o.staff_id
WHERE o.store_id <> s.store_id;

SELECT
    MIN(quantity) AS min_order_item_quantity,
    MAX(quantity) AS max_order_item_quantity,
    MIN(list_price) AS min_order_item_price,
    MAX(list_price) AS max_order_item_price,
    MIN(discount) AS min_discount,
    MAX(discount) AS max_discount
FROM sales.order_items;

SELECT
    MIN(quantity) AS min_stock_quantity,
    MAX(quantity) AS max_stock_quantity,
    AVG(CAST(quantity AS DECIMAL(18,2))) AS avg_stock_quantity
FROM production.stocks;

