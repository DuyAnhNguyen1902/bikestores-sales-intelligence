/*
Purpose: Create explicit staging tables for all BikeStores analytical sources.
Design: Source business keys are enforced; source relationships are validated separately.
*/

USE BikeStoresDW;
GO

SET NOCOUNT ON;

IF SCHEMA_ID('stg') IS NULL
    THROW 50001, 'Schema stg does not exist. Run 00_create_schemas_and_metadata.sql first in the BikeStores database.', 1;
GO

IF OBJECT_ID('stg.customers', 'U') IS NULL
CREATE TABLE stg.customers (
    customer_id INT NOT NULL CONSTRAINT PK_stg_customers PRIMARY KEY,
    first_name VARCHAR(255) NOT NULL,
    last_name VARCHAR(255) NOT NULL,
    full_name VARCHAR(511) NOT NULL,
    phone VARCHAR(25) NULL,
    email VARCHAR(255) NOT NULL,
    street VARCHAR(255) NULL,
    city VARCHAR(50) NULL,
    state VARCHAR(25) NULL,
    zip_code VARCHAR(5) NULL,
    loaded_at DATETIME2(3) NOT NULL
);

IF OBJECT_ID('stg.stores', 'U') IS NULL
CREATE TABLE stg.stores (
    store_id INT NOT NULL CONSTRAINT PK_stg_stores PRIMARY KEY,
    store_name VARCHAR(255) NOT NULL,
    phone VARCHAR(25) NULL,
    email VARCHAR(255) NULL,
    street VARCHAR(255) NULL,
    city VARCHAR(255) NULL,
    state VARCHAR(10) NULL,
    zip_code VARCHAR(5) NULL,
    loaded_at DATETIME2(3) NOT NULL
);

IF OBJECT_ID('stg.staffs', 'U') IS NULL
CREATE TABLE stg.staffs (
    staff_id INT NOT NULL CONSTRAINT PK_stg_staffs PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    full_name VARCHAR(101) NOT NULL,
    email VARCHAR(255) NOT NULL,
    phone VARCHAR(25) NULL,
    is_active BIT NOT NULL,
    store_id INT NOT NULL,
    manager_id INT NULL,
    loaded_at DATETIME2(3) NOT NULL
);

IF OBJECT_ID('stg.categories', 'U') IS NULL
CREATE TABLE stg.categories (
    category_id INT NOT NULL CONSTRAINT PK_stg_categories PRIMARY KEY,
    category_name VARCHAR(255) NOT NULL,
    loaded_at DATETIME2(3) NOT NULL
);

IF OBJECT_ID('stg.brands', 'U') IS NULL
CREATE TABLE stg.brands (
    brand_id INT NOT NULL CONSTRAINT PK_stg_brands PRIMARY KEY,
    brand_name VARCHAR(255) NOT NULL,
    loaded_at DATETIME2(3) NOT NULL
);

IF OBJECT_ID('stg.products', 'U') IS NULL
CREATE TABLE stg.products (
    product_id INT NOT NULL CONSTRAINT PK_stg_products PRIMARY KEY,
    product_name VARCHAR(255) NOT NULL,
    brand_id INT NOT NULL,
    category_id INT NOT NULL,
    model_year SMALLINT NOT NULL,
    current_list_price DECIMAL(10,2) NOT NULL,
    loaded_at DATETIME2(3) NOT NULL
);

IF OBJECT_ID('stg.orders', 'U') IS NULL
CREATE TABLE stg.orders (
    order_id INT NOT NULL CONSTRAINT PK_stg_orders PRIMARY KEY,
    customer_id INT NULL,
    order_status TINYINT NOT NULL,
    order_status_name VARCHAR(20) NOT NULL,
    order_date DATE NOT NULL,
    required_date DATE NOT NULL,
    shipped_date DATE NULL,
    store_id INT NOT NULL,
    staff_id INT NOT NULL,
    is_completed BIT NOT NULL,
    is_shipped_on_time BIT NULL,
    loaded_at DATETIME2(3) NOT NULL
);

IF OBJECT_ID('stg.order_items', 'U') IS NULL
CREATE TABLE stg.order_items (
    order_id INT NOT NULL,
    item_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL,
    transaction_list_price DECIMAL(10,2) NOT NULL,
    discount_rate DECIMAL(4,2) NOT NULL,
    gross_amount DECIMAL(18,4) NOT NULL,
    discount_amount DECIMAL(18,4) NOT NULL,
    net_amount DECIMAL(18,4) NOT NULL,
    loaded_at DATETIME2(3) NOT NULL,
    CONSTRAINT PK_stg_order_items PRIMARY KEY CLUSTERED (order_id, item_id)
);

IF OBJECT_ID('stg.stocks', 'U') IS NULL
CREATE TABLE stg.stocks (
    store_id INT NOT NULL,
    product_id INT NOT NULL,
    stock_quantity INT NOT NULL,
    is_out_of_stock BIT NOT NULL,
    snapshot_date DATE NOT NULL,
    loaded_at DATETIME2(3) NOT NULL,
    CONSTRAINT PK_stg_stocks PRIMARY KEY CLUSTERED (store_id, product_id)
);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('stg.orders') AND name = 'IX_stg_orders_order_date')
    CREATE INDEX IX_stg_orders_order_date ON stg.orders (order_date) INCLUDE (order_status, customer_id, store_id, staff_id);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('stg.order_items') AND name = 'IX_stg_order_items_product')
    CREATE INDEX IX_stg_order_items_product ON stg.order_items (product_id) INCLUDE (quantity, net_amount);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('stg.stocks') AND name = 'IX_stg_stocks_product')
    CREATE INDEX IX_stg_stocks_product ON stg.stocks (product_id) INCLUDE (store_id, stock_quantity);
GO
