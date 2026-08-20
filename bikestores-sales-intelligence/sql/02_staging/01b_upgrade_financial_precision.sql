/*
Purpose: Upgrade existing staging amount columns from scale 2 to scale 4.
Why: quantity * list_price * discount can produce four decimal places. Rounding
     each order line to two decimals caused a 6.10 revenue reconciliation gap.
Safety: Widening decimal scale preserves existing values.
Run after 01_create_staging_tables.sql and before 02_load_staging.sql.
*/

USE BikeStoresDW;
GO

IF OBJECT_ID('stg.order_items', 'U') IS NULL
    THROW 50004, 'Table stg.order_items does not exist. Run 01_create_staging_tables.sql first.', 1;
GO

IF EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID('stg.order_items')
      AND name = 'IX_stg_order_items_product'
)
    DROP INDEX IX_stg_order_items_product ON stg.order_items;
GO

ALTER TABLE stg.order_items ALTER COLUMN gross_amount DECIMAL(18,4) NOT NULL;
ALTER TABLE stg.order_items ALTER COLUMN discount_amount DECIMAL(18,4) NOT NULL;
ALTER TABLE stg.order_items ALTER COLUMN net_amount DECIMAL(18,4) NOT NULL;
GO

CREATE INDEX IX_stg_order_items_product
    ON stg.order_items (product_id)
    INCLUDE (quantity, net_amount);
GO

SELECT
    c.name AS column_name,
    TYPE_NAME(c.user_type_id) AS data_type,
    c.precision,
    c.scale
FROM sys.columns c
WHERE c.object_id = OBJECT_ID('stg.order_items')
  AND c.name IN ('gross_amount', 'discount_amount', 'net_amount')
ORDER BY c.column_id;
GO
