/*
Purpose: Profile nulls in columns required for analytics.
Safety: Read-only.
*/

USE BikeStores;
GO

SET NOCOUNT ON;

SELECT 'sales.customers' AS table_name, COUNT_BIG(*) AS total_rows,
       SUM(CASE WHEN first_name IS NULL THEN 1 ELSE 0 END) AS null_first_name,
       SUM(CASE WHEN last_name IS NULL THEN 1 ELSE 0 END) AS null_last_name,
       SUM(CASE WHEN email IS NULL THEN 1 ELSE 0 END) AS null_email,
       SUM(CASE WHEN phone IS NULL THEN 1 ELSE 0 END) AS null_phone,
       SUM(CASE WHEN city IS NULL THEN 1 ELSE 0 END) AS null_city,
       SUM(CASE WHEN state IS NULL THEN 1 ELSE 0 END) AS null_state
FROM sales.customers;

SELECT 'sales.orders' AS table_name, COUNT_BIG(*) AS total_rows,
       SUM(CASE WHEN customer_id IS NULL THEN 1 ELSE 0 END) AS null_customer_id,
       SUM(CASE WHEN order_status IS NULL THEN 1 ELSE 0 END) AS null_order_status,
       SUM(CASE WHEN order_date IS NULL THEN 1 ELSE 0 END) AS null_order_date,
       SUM(CASE WHEN required_date IS NULL THEN 1 ELSE 0 END) AS null_required_date,
       SUM(CASE WHEN shipped_date IS NULL THEN 1 ELSE 0 END) AS null_shipped_date,
       SUM(CASE WHEN store_id IS NULL THEN 1 ELSE 0 END) AS null_store_id,
       SUM(CASE WHEN staff_id IS NULL THEN 1 ELSE 0 END) AS null_staff_id
FROM sales.orders;

SELECT 'sales.order_items' AS table_name, COUNT_BIG(*) AS total_rows,
       SUM(CASE WHEN product_id IS NULL THEN 1 ELSE 0 END) AS null_product_id,
       SUM(CASE WHEN quantity IS NULL THEN 1 ELSE 0 END) AS null_quantity,
       SUM(CASE WHEN list_price IS NULL THEN 1 ELSE 0 END) AS null_list_price,
       SUM(CASE WHEN discount IS NULL THEN 1 ELSE 0 END) AS null_discount
FROM sales.order_items;

SELECT 'production.products' AS table_name, COUNT_BIG(*) AS total_rows,
       SUM(CASE WHEN product_name IS NULL THEN 1 ELSE 0 END) AS null_product_name,
       SUM(CASE WHEN brand_id IS NULL THEN 1 ELSE 0 END) AS null_brand_id,
       SUM(CASE WHEN category_id IS NULL THEN 1 ELSE 0 END) AS null_category_id,
       SUM(CASE WHEN model_year IS NULL THEN 1 ELSE 0 END) AS null_model_year,
       SUM(CASE WHEN list_price IS NULL THEN 1 ELSE 0 END) AS null_list_price
FROM production.products;

