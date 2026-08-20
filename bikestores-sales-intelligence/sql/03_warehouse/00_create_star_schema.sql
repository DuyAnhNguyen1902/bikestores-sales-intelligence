/*
Purpose: Create dimensional warehouse tables, keys, constraints and indexes.
Target: Microsoft SQL Server.
Prerequisite: Validated staging layer.
*/

USE BikeStoresDW;
GO

SET NOCOUNT ON;

IF SCHEMA_ID('dw') IS NULL
    THROW 50100, 'Schema dw does not exist. Run staging setup first.', 1;
GO

IF OBJECT_ID('dw.dim_date', 'U') IS NULL
CREATE TABLE dw.dim_date (
    date_key INT NOT NULL CONSTRAINT PK_dim_date PRIMARY KEY,
    full_date DATE NULL,
    calendar_year SMALLINT NOT NULL,
    calendar_quarter TINYINT NOT NULL,
    month_number TINYINT NOT NULL,
    month_name VARCHAR(10) NOT NULL,
    year_month CHAR(7) NOT NULL,
    day_of_month TINYINT NOT NULL,
    day_of_week TINYINT NOT NULL,
    day_name VARCHAR(10) NOT NULL,
    is_weekend BIT NOT NULL,
    loaded_at DATETIME2(3) NOT NULL,
    CONSTRAINT UQ_dim_date_full_date UNIQUE (full_date)
);

IF OBJECT_ID('dw.dim_customer', 'U') IS NULL
CREATE TABLE dw.dim_customer (
    customer_key INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_dim_customer PRIMARY KEY,
    customer_id INT NOT NULL,
    full_name VARCHAR(511) NOT NULL,
    phone VARCHAR(25) NULL,
    has_phone BIT NOT NULL,
    email VARCHAR(255) NOT NULL,
    street VARCHAR(255) NULL,
    city VARCHAR(50) NULL,
    state VARCHAR(25) NULL,
    zip_code VARCHAR(5) NULL,
    created_at DATETIME2(3) NOT NULL,
    updated_at DATETIME2(3) NOT NULL,
    CONSTRAINT UQ_dim_customer_customer_id UNIQUE (customer_id)
);

IF OBJECT_ID('dw.dim_product', 'U') IS NULL
CREATE TABLE dw.dim_product (
    product_key INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_dim_product PRIMARY KEY,
    product_id INT NOT NULL,
    product_name VARCHAR(255) NOT NULL,
    brand_id INT NOT NULL,
    brand_name VARCHAR(255) NOT NULL,
    category_id INT NOT NULL,
    category_name VARCHAR(255) NOT NULL,
    model_year SMALLINT NOT NULL,
    current_list_price DECIMAL(10,2) NOT NULL,
    created_at DATETIME2(3) NOT NULL,
    updated_at DATETIME2(3) NOT NULL,
    CONSTRAINT UQ_dim_product_product_id UNIQUE (product_id)
);

IF OBJECT_ID('dw.dim_store', 'U') IS NULL
CREATE TABLE dw.dim_store (
    store_key INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_dim_store PRIMARY KEY,
    store_id INT NOT NULL,
    store_name VARCHAR(255) NOT NULL,
    phone VARCHAR(25) NULL,
    email VARCHAR(255) NULL,
    street VARCHAR(255) NULL,
    city VARCHAR(255) NULL,
    state VARCHAR(10) NULL,
    zip_code VARCHAR(5) NULL,
    created_at DATETIME2(3) NOT NULL,
    updated_at DATETIME2(3) NOT NULL,
    CONSTRAINT UQ_dim_store_store_id UNIQUE (store_id)
);

IF OBJECT_ID('dw.dim_staff', 'U') IS NULL
CREATE TABLE dw.dim_staff (
    staff_key INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_dim_staff PRIMARY KEY,
    staff_id INT NOT NULL,
    full_name VARCHAR(101) NOT NULL,
    email VARCHAR(255) NOT NULL,
    phone VARCHAR(25) NULL,
    is_active BIT NOT NULL,
    store_id INT NOT NULL,
    store_name VARCHAR(255) NOT NULL,
    manager_id INT NULL,
    manager_name VARCHAR(101) NULL,
    created_at DATETIME2(3) NOT NULL,
    updated_at DATETIME2(3) NOT NULL,
    CONSTRAINT UQ_dim_staff_staff_id UNIQUE (staff_id)
);

IF OBJECT_ID('dw.fact_sales', 'U') IS NULL
CREATE TABLE dw.fact_sales (
    sales_key BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_fact_sales PRIMARY KEY,
    order_id INT NOT NULL,
    item_id INT NOT NULL,
    order_date_key INT NOT NULL,
    required_date_key INT NOT NULL,
    shipped_date_key INT NOT NULL,
    customer_key INT NOT NULL,
    product_key INT NOT NULL,
    store_key INT NOT NULL,
    staff_key INT NOT NULL,
    order_status TINYINT NOT NULL,
    order_status_name VARCHAR(20) NOT NULL,
    is_completed BIT NOT NULL,
    is_shipped_on_time BIT NULL,
    quantity INT NOT NULL,
    transaction_list_price DECIMAL(10,2) NOT NULL,
    discount_rate DECIMAL(4,2) NOT NULL,
    gross_amount DECIMAL(18,4) NOT NULL,
    discount_amount DECIMAL(18,4) NOT NULL,
    net_amount DECIMAL(18,4) NOT NULL,
    loaded_at DATETIME2(3) NOT NULL,
    CONSTRAINT UQ_fact_sales_order_item UNIQUE (order_id, item_id),
    CONSTRAINT FK_fact_sales_order_date FOREIGN KEY (order_date_key) REFERENCES dw.dim_date(date_key),
    CONSTRAINT FK_fact_sales_required_date FOREIGN KEY (required_date_key) REFERENCES dw.dim_date(date_key),
    CONSTRAINT FK_fact_sales_shipped_date FOREIGN KEY (shipped_date_key) REFERENCES dw.dim_date(date_key),
    CONSTRAINT FK_fact_sales_customer FOREIGN KEY (customer_key) REFERENCES dw.dim_customer(customer_key),
    CONSTRAINT FK_fact_sales_product FOREIGN KEY (product_key) REFERENCES dw.dim_product(product_key),
    CONSTRAINT FK_fact_sales_store FOREIGN KEY (store_key) REFERENCES dw.dim_store(store_key),
    CONSTRAINT FK_fact_sales_staff FOREIGN KEY (staff_key) REFERENCES dw.dim_staff(staff_key)
);

IF OBJECT_ID('dw.fact_inventory_snapshot', 'U') IS NULL
CREATE TABLE dw.fact_inventory_snapshot (
    inventory_snapshot_key BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_fact_inventory_snapshot PRIMARY KEY,
    snapshot_date_key INT NOT NULL,
    store_key INT NOT NULL,
    product_key INT NOT NULL,
    stock_quantity INT NOT NULL,
    is_out_of_stock BIT NOT NULL,
    loaded_at DATETIME2(3) NOT NULL,
    CONSTRAINT UQ_fact_inventory_snapshot UNIQUE (snapshot_date_key, store_key, product_key),
    CONSTRAINT FK_inventory_snapshot_date FOREIGN KEY (snapshot_date_key) REFERENCES dw.dim_date(date_key),
    CONSTRAINT FK_inventory_snapshot_store FOREIGN KEY (store_key) REFERENCES dw.dim_store(store_key),
    CONSTRAINT FK_inventory_snapshot_product FOREIGN KEY (product_key) REFERENCES dw.dim_product(product_key)
);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dw.fact_sales') AND name = 'IX_fact_sales_order_date')
    CREATE INDEX IX_fact_sales_order_date ON dw.fact_sales (order_date_key) INCLUDE (is_completed, net_amount, quantity);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dw.fact_sales') AND name = 'IX_fact_sales_product')
    CREATE INDEX IX_fact_sales_product ON dw.fact_sales (product_key) INCLUDE (order_date_key, is_completed, net_amount, quantity);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dw.fact_sales') AND name = 'IX_fact_sales_customer')
    CREATE INDEX IX_fact_sales_customer ON dw.fact_sales (customer_key) INCLUDE (order_id, order_date_key, is_completed, net_amount);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dw.fact_inventory_snapshot') AND name = 'IX_inventory_product_date')
    CREATE INDEX IX_inventory_product_date ON dw.fact_inventory_snapshot (product_key, snapshot_date_key) INCLUDE (store_key, stock_quantity);
GO
