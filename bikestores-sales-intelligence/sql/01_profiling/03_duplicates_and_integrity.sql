/*
Purpose: Discover duplicate business grains and broken relationships.
Safety: Read-only.
Expected result: failed_rows = 0 for every check.
*/

USE BikeStores;
GO

SET NOCOUNT ON;

SELECT 'duplicate_customer_id' AS check_name, COUNT_BIG(*) AS failed_rows
FROM (
    SELECT customer_id FROM sales.customers GROUP BY customer_id HAVING COUNT(*) > 1
) d
UNION ALL
SELECT 'duplicate_order_id', COUNT_BIG(*)
FROM (
    SELECT order_id FROM sales.orders GROUP BY order_id HAVING COUNT(*) > 1
) d
UNION ALL
SELECT 'duplicate_order_item_grain', COUNT_BIG(*)
FROM (
    SELECT order_id, item_id FROM sales.order_items GROUP BY order_id, item_id HAVING COUNT(*) > 1
) d
UNION ALL
SELECT 'duplicate_product_id', COUNT_BIG(*)
FROM (
    SELECT product_id FROM production.products GROUP BY product_id HAVING COUNT(*) > 1
) d
UNION ALL
SELECT 'duplicate_stock_grain', COUNT_BIG(*)
FROM (
    SELECT store_id, product_id FROM production.stocks GROUP BY store_id, product_id HAVING COUNT(*) > 1
) d;

SELECT 'order_without_customer' AS check_name, COUNT_BIG(*) AS failed_rows
FROM sales.orders o
LEFT JOIN sales.customers c ON c.customer_id = o.customer_id
WHERE c.customer_id IS NULL
UNION ALL
SELECT 'order_without_store', COUNT_BIG(*)
FROM sales.orders o
LEFT JOIN sales.stores s ON s.store_id = o.store_id
WHERE s.store_id IS NULL
UNION ALL
SELECT 'order_without_staff', COUNT_BIG(*)
FROM sales.orders o
LEFT JOIN sales.staffs s ON s.staff_id = o.staff_id
WHERE s.staff_id IS NULL
UNION ALL
SELECT 'order_item_without_order', COUNT_BIG(*)
FROM sales.order_items oi
LEFT JOIN sales.orders o ON o.order_id = oi.order_id
WHERE o.order_id IS NULL
UNION ALL
SELECT 'order_item_without_product', COUNT_BIG(*)
FROM sales.order_items oi
LEFT JOIN production.products p ON p.product_id = oi.product_id
WHERE p.product_id IS NULL
UNION ALL
SELECT 'product_without_brand', COUNT_BIG(*)
FROM production.products p
LEFT JOIN production.brands b ON b.brand_id = p.brand_id
WHERE b.brand_id IS NULL
UNION ALL
SELECT 'product_without_category', COUNT_BIG(*)
FROM production.products p
LEFT JOIN production.categories c ON c.category_id = p.category_id
WHERE c.category_id IS NULL
UNION ALL
SELECT 'stock_without_product', COUNT_BIG(*)
FROM production.stocks st
LEFT JOIN production.products p ON p.product_id = st.product_id
WHERE p.product_id IS NULL
UNION ALL
SELECT 'stock_without_store', COUNT_BIG(*)
FROM production.stocks st
LEFT JOIN sales.stores s ON s.store_id = st.store_id
WHERE s.store_id IS NULL;

