/* Transactionally rebuild report-ready data marts. */

USE BikeStoresDW;
GO

IF OBJECT_ID('metadata.etl_run','U') IS NULL
    THROW 50210, 'Table metadata.etl_run does not exist. Run the staging setup first.', 1;
IF OBJECT_ID('dw.fact_sales','U') IS NULL OR OBJECT_ID('dw.fact_inventory_snapshot','U') IS NULL
    THROW 50211, 'Warehouse facts do not exist. Run and validate sql/03_warehouse first.', 1;
IF OBJECT_ID('mart.sales_monthly','U') IS NULL
   OR OBJECT_ID('mart.product_monthly','U') IS NULL
   OR OBJECT_ID('mart.staff_monthly','U') IS NULL
   OR OBJECT_ID('mart.customer_rfm','U') IS NULL
   OR OBJECT_ID('mart.inventory_risk','U') IS NULL
    THROW 50212, 'Mart tables do not exist. Run 00_create_data_marts.sql first.', 1;
GO

CREATE OR ALTER PROCEDURE mart.usp_refresh_bikestores
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @run_id BIGINT,@rows BIGINT=0,@loaded_at DATETIME2(3)=SYSUTCDATETIME();
    DECLARE @analysis_date DATE=(SELECT DATEADD(DAY,1,MAX(d.full_date)) FROM dw.fact_sales f JOIN dw.dim_date d ON d.date_key=f.order_date_key WHERE f.is_completed=1);
    DECLARE @analysis_date_key INT=CONVERT(INT,CONVERT(CHAR(8),@analysis_date,112));

    INSERT INTO metadata.etl_run(pipeline_name,started_at,run_status)
    VALUES('mart.usp_refresh_bikestores',@loaded_at,'RUNNING');
    SET @run_id=SCOPE_IDENTITY();

    BEGIN TRY
        IF @analysis_date IS NULL
            THROW 50213, 'No completed sales exist; RFM analysis date cannot be derived.', 1;

        BEGIN TRANSACTION;
        TRUNCATE TABLE mart.sales_monthly;
        TRUNCATE TABLE mart.product_monthly;
        TRUNCATE TABLE mart.staff_monthly;
        TRUNCATE TABLE mart.customer_rfm;
        TRUNCATE TABLE mart.inventory_risk;

        INSERT INTO mart.sales_monthly
        SELECT d.calendar_year*10000+d.month_number*100+1,d.year_month,d.calendar_year,d.month_number,
            s.store_key,s.store_id,s.store_name,p.category_id,p.category_name,
            COUNT(DISTINCT f.order_id),COUNT(DISTINCT f.customer_key),SUM(f.quantity),
            SUM(f.gross_amount),SUM(f.discount_amount),SUM(f.net_amount),
            CAST(SUM(f.net_amount)/NULLIF(COUNT(DISTINCT f.order_id),0) AS DECIMAL(18,4)),
            CAST(SUM(f.net_amount)/NULLIF(SUM(f.quantity),0) AS DECIMAL(18,4)),
            CAST(SUM(f.discount_amount)/NULLIF(SUM(f.gross_amount),0) AS DECIMAL(9,6)),@loaded_at
        FROM dw.fact_sales f JOIN dw.dim_date d ON d.date_key=f.order_date_key
        JOIN dw.dim_store s ON s.store_key=f.store_key JOIN dw.dim_product p ON p.product_key=f.product_key
        WHERE f.is_completed=1
        GROUP BY d.calendar_year,d.month_number,d.year_month,s.store_key,s.store_id,s.store_name,p.category_id,p.category_name;
        SET @rows+=@@ROWCOUNT;

        INSERT INTO mart.product_monthly
        SELECT d.calendar_year*10000+d.month_number*100+1,d.year_month,s.store_key,s.store_name,
            p.product_key,p.product_id,p.product_name,p.brand_name,p.category_name,
            COUNT(DISTINCT f.order_id),SUM(f.quantity),SUM(f.gross_amount),SUM(f.discount_amount),SUM(f.net_amount),@loaded_at
        FROM dw.fact_sales f JOIN dw.dim_date d ON d.date_key=f.order_date_key
        JOIN dw.dim_store s ON s.store_key=f.store_key JOIN dw.dim_product p ON p.product_key=f.product_key
        WHERE f.is_completed=1
        GROUP BY d.calendar_year,d.month_number,d.year_month,s.store_key,s.store_name,p.product_key,p.product_id,p.product_name,p.brand_name,p.category_name;
        SET @rows+=@@ROWCOUNT;

        INSERT INTO mart.staff_monthly
        SELECT d.calendar_year*10000+d.month_number*100+1,d.year_month,st.store_key,st.store_name,
            sf.staff_key,sf.staff_id,sf.full_name,COUNT(DISTINCT f.order_id),COUNT(DISTINCT f.customer_key),SUM(f.quantity),SUM(f.net_amount),
            CAST(SUM(f.net_amount)/NULLIF(COUNT(DISTINCT f.order_id),0) AS DECIMAL(18,4)),
            COUNT(DISTINCT CASE WHEN f.is_shipped_on_time=1 THEN f.order_id END),
            COUNT(DISTINCT CASE WHEN f.shipped_date_key<>0 THEN f.order_id END),
            CAST(COUNT(DISTINCT CASE WHEN f.is_shipped_on_time=1 THEN f.order_id END)*1.0/
                 NULLIF(COUNT(DISTINCT CASE WHEN f.shipped_date_key<>0 THEN f.order_id END),0) AS DECIMAL(9,6)),@loaded_at
        FROM dw.fact_sales f JOIN dw.dim_date d ON d.date_key=f.order_date_key
        JOIN dw.dim_store st ON st.store_key=f.store_key JOIN dw.dim_staff sf ON sf.staff_key=f.staff_key
        WHERE f.is_completed=1
        GROUP BY d.calendar_year,d.month_number,d.year_month,st.store_key,st.store_name,sf.staff_key,sf.staff_id,sf.full_name;
        SET @rows+=@@ROWCOUNT;

        ;WITH base AS (
            SELECT f.customer_key,c.customer_id,c.full_name,MIN(d.full_date) first_order_date,MAX(d.full_date) last_order_date,
                DATEDIFF(DAY,MAX(d.full_date),@analysis_date) recency_days,COUNT(DISTINCT f.order_id) frequency_orders,SUM(f.net_amount) monetary_value
            FROM dw.fact_sales f JOIN dw.dim_customer c ON c.customer_key=f.customer_key
            JOIN dw.dim_date d ON d.date_key=f.order_date_key WHERE f.is_completed=1
            GROUP BY f.customer_key,c.customer_id,c.full_name
        ), scored AS (
            SELECT *,NTILE(5) OVER(ORDER BY recency_days DESC) r_score,
                NTILE(5) OVER(ORDER BY frequency_orders ASC) f_score,
                NTILE(5) OVER(ORDER BY monetary_value ASC) m_score FROM base
        )
        INSERT INTO mart.customer_rfm
        SELECT @analysis_date_key,customer_key,customer_id,full_name,first_order_date,last_order_date,recency_days,frequency_orders,monetary_value,
            CAST(monetary_value/NULLIF(frequency_orders,0) AS DECIMAL(18,4)),r_score,f_score,m_score,
            CONCAT(r_score,f_score,m_score),
            CASE WHEN r_score>=4 AND f_score>=4 AND m_score>=4 THEN 'Champions'
                 WHEN f_score>=4 AND r_score>=3 THEN 'Loyal'
                 WHEN r_score>=4 AND f_score<=3 THEN 'Potential'
                 WHEN r_score<=2 AND f_score>=3 THEN 'At Risk'
                 WHEN r_score<=2 AND f_score<=2 THEN 'Lost'
                 ELSE 'Needs Attention' END,@loaded_at
        FROM scored;
        SET @rows+=@@ROWCOUNT;

        DECLARE @latest_inventory_snapshot_key INT = (
            SELECT MAX(snapshot_date_key)
            FROM dw.fact_inventory_snapshot
        );

        IF @latest_inventory_snapshot_key IS NULL
            THROW 50214, 'No warehouse inventory snapshot exists.', 1;

        ;WITH demand AS (
            SELECT store_key,product_key,SUM(quantity) units_sold,SUM(net_amount) net_revenue
            FROM dw.fact_sales WHERE is_completed=1 GROUP BY store_key,product_key
        ), base AS (
            SELECT i.snapshot_date_key,i.store_key,s.store_name,i.product_key,p.product_id,p.product_name,p.brand_name,p.category_name,
                i.stock_quantity,COALESCE(d.units_sold,0) historical_units_sold,COALESCE(d.net_revenue,0) historical_net_revenue
            FROM dw.fact_inventory_snapshot i JOIN dw.dim_store s ON s.store_key=i.store_key
            JOIN dw.dim_product p ON p.product_key=i.product_key
            LEFT JOIN demand d ON d.store_key=i.store_key AND d.product_key=i.product_key
            WHERE i.snapshot_date_key=@latest_inventory_snapshot_key
        ), scored AS (
            SELECT *,AVG(CAST(historical_units_sold AS DECIMAL(18,4))) OVER(PARTITION BY snapshot_date_key,store_key) avg_units FROM base
        )
        INSERT INTO mart.inventory_risk
        SELECT snapshot_date_key,store_key,store_name,product_key,product_id,product_name,brand_name,category_name,
            stock_quantity,historical_units_sold,historical_net_revenue,avg_units,
            CASE WHEN stock_quantity=0 AND historical_units_sold>0 THEN 'Critical'
                 WHEN stock_quantity<=5 AND historical_units_sold>=avg_units THEN 'High'
                 WHEN stock_quantity<=5 THEN 'Watch' ELSE 'Healthy' END,@loaded_at
        FROM scored;
        SET @rows+=@@ROWCOUNT;

        COMMIT TRANSACTION;
        UPDATE metadata.etl_run SET ended_at=SYSUTCDATETIME(),run_status='SUCCESS',rows_loaded=@rows WHERE run_id=@run_id;
        SELECT @run_id run_id,'SUCCESS' run_status,@rows rows_loaded,@analysis_date analysis_date;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        UPDATE metadata.etl_run SET ended_at=SYSUTCDATETIME(),run_status='FAILED',rows_loaded=0,error_number=ERROR_NUMBER(),error_message=ERROR_MESSAGE() WHERE run_id=@run_id;
        THROW;
    END CATCH;
END;
GO

EXEC mart.usp_refresh_bikestores;
GO
