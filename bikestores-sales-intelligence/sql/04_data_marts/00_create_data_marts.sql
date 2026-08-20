/* Create report-ready marts in the separate BikeStoresDW database. */

USE BikeStoresDW;
GO

SET NOCOUNT ON;

IF SCHEMA_ID('mart') IS NULL THROW 50200, 'Schema mart does not exist.', 1;
IF OBJECT_ID('dw.fact_sales','U') IS NULL THROW 50201, 'Validated warehouse is required.', 1;
GO

IF OBJECT_ID('mart.sales_monthly','U') IS NULL
CREATE TABLE mart.sales_monthly (
    month_start_date_key INT NOT NULL,
    year_month CHAR(7) NOT NULL,
    calendar_year SMALLINT NOT NULL,
    month_number TINYINT NOT NULL,
    store_key INT NOT NULL,
    store_id INT NOT NULL,
    store_name VARCHAR(255) NOT NULL,
    category_id INT NOT NULL,
    category_name VARCHAR(255) NOT NULL,
    completed_orders INT NOT NULL,
    unique_customers INT NOT NULL,
    units_sold INT NOT NULL,
    gross_revenue DECIMAL(18,4) NOT NULL,
    discount_amount DECIMAL(18,4) NOT NULL,
    net_revenue DECIMAL(18,4) NOT NULL,
    average_order_value DECIMAL(18,4) NOT NULL,
    average_selling_price DECIMAL(18,4) NOT NULL,
    effective_discount_rate DECIMAL(9,6) NOT NULL,
    loaded_at DATETIME2(3) NOT NULL,
    CONSTRAINT PK_mart_sales_monthly PRIMARY KEY (month_start_date_key,store_key,category_id)
);

IF OBJECT_ID('mart.product_monthly','U') IS NULL
CREATE TABLE mart.product_monthly (
    month_start_date_key INT NOT NULL,
    year_month CHAR(7) NOT NULL,
    store_key INT NOT NULL,
    store_name VARCHAR(255) NOT NULL,
    product_key INT NOT NULL,
    product_id INT NOT NULL,
    product_name VARCHAR(255) NOT NULL,
    brand_name VARCHAR(255) NOT NULL,
    category_name VARCHAR(255) NOT NULL,
    completed_orders INT NOT NULL,
    units_sold INT NOT NULL,
    gross_revenue DECIMAL(18,4) NOT NULL,
    discount_amount DECIMAL(18,4) NOT NULL,
    net_revenue DECIMAL(18,4) NOT NULL,
    loaded_at DATETIME2(3) NOT NULL,
    CONSTRAINT PK_mart_product_monthly PRIMARY KEY (month_start_date_key,store_key,product_key)
);

IF OBJECT_ID('mart.staff_monthly','U') IS NULL
CREATE TABLE mart.staff_monthly (
    month_start_date_key INT NOT NULL,
    year_month CHAR(7) NOT NULL,
    store_key INT NOT NULL,
    store_name VARCHAR(255) NOT NULL,
    staff_key INT NOT NULL,
    staff_id INT NOT NULL,
    staff_name VARCHAR(101) NOT NULL,
    completed_orders INT NOT NULL,
    unique_customers INT NOT NULL,
    units_sold INT NOT NULL,
    net_revenue DECIMAL(18,4) NOT NULL,
    average_order_value DECIMAL(18,4) NOT NULL,
    on_time_shipped_orders INT NOT NULL,
    shipped_orders INT NOT NULL,
    on_time_shipping_rate DECIMAL(9,6) NULL,
    loaded_at DATETIME2(3) NOT NULL,
    CONSTRAINT PK_mart_staff_monthly PRIMARY KEY (month_start_date_key,store_key,staff_key)
);

IF OBJECT_ID('mart.customer_rfm','U') IS NULL
CREATE TABLE mart.customer_rfm (
    analysis_date_key INT NOT NULL,
    customer_key INT NOT NULL,
    customer_id INT NOT NULL,
    customer_name VARCHAR(511) NOT NULL,
    first_order_date DATE NOT NULL,
    last_order_date DATE NOT NULL,
    recency_days INT NOT NULL,
    frequency_orders INT NOT NULL,
    monetary_value DECIMAL(18,4) NOT NULL,
    average_order_value DECIMAL(18,4) NOT NULL,
    r_score TINYINT NOT NULL,
    f_score TINYINT NOT NULL,
    m_score TINYINT NOT NULL,
    rfm_score CHAR(3) NOT NULL,
    segment_name VARCHAR(30) NOT NULL,
    loaded_at DATETIME2(3) NOT NULL,
    CONSTRAINT PK_mart_customer_rfm PRIMARY KEY (analysis_date_key,customer_key)
);

IF OBJECT_ID('mart.inventory_risk','U') IS NULL
CREATE TABLE mart.inventory_risk (
    snapshot_date_key INT NOT NULL,
    store_key INT NOT NULL,
    store_name VARCHAR(255) NOT NULL,
    product_key INT NOT NULL,
    product_id INT NOT NULL,
    product_name VARCHAR(255) NOT NULL,
    brand_name VARCHAR(255) NOT NULL,
    category_name VARCHAR(255) NOT NULL,
    stock_quantity INT NOT NULL,
    historical_units_sold INT NOT NULL,
    historical_net_revenue DECIMAL(18,4) NOT NULL,
    store_avg_product_units DECIMAL(18,4) NOT NULL,
    risk_level VARCHAR(15) NOT NULL,
    loaded_at DATETIME2(3) NOT NULL,
    CONSTRAINT PK_mart_inventory_risk PRIMARY KEY (snapshot_date_key,store_key,product_key)
);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('mart.customer_rfm') AND name='IX_customer_rfm_segment')
    CREATE INDEX IX_customer_rfm_segment ON mart.customer_rfm (analysis_date_key,segment_name)
    INCLUDE (customer_key,recency_days,frequency_orders,monetary_value);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('mart.inventory_risk') AND name='IX_inventory_risk_level')
    CREATE INDEX IX_inventory_risk_level ON mart.inventory_risk (snapshot_date_key,risk_level)
    INCLUDE (store_key,product_key,stock_quantity,historical_units_sold,historical_net_revenue);
GO
