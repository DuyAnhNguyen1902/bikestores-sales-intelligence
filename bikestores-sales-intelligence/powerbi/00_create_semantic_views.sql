/* Create clean Power BI dimension views. Run once in BikeStoresDW before connecting Power BI. */

USE BikeStoresDW;
GO

CREATE OR ALTER VIEW mart.vw_dim_date_powerbi
AS
SELECT
    date_key,full_date,calendar_year,calendar_quarter,month_number,
    month_name,year_month,day_of_month,day_of_week,day_name,is_weekend
FROM dw.dim_date
WHERE date_key<>0;
GO

CREATE OR ALTER VIEW mart.vw_dim_customer_analytics
AS
SELECT
    c.customer_key,c.customer_id,c.full_name,c.phone,c.has_phone,c.email,
    c.street,c.city,c.state,c.zip_code,
    r.analysis_date_key,r.first_order_date,r.last_order_date,r.recency_days,
    r.frequency_orders,r.monetary_value,r.average_order_value,
    r.r_score,r.f_score,r.m_score,r.rfm_score,r.segment_name
FROM dw.dim_customer c
LEFT JOIN mart.customer_rfm r ON r.customer_key=c.customer_key;
GO
