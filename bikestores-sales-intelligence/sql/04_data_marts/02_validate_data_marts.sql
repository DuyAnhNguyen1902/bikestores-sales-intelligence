/* Validate mart grains, customer coverage, inventory coverage and revenue. */

USE BikeStoresDW;
GO

SET NOCOUNT ON;

SELECT 'duplicate_sales_monthly_grain' check_name,COUNT_BIG(*) failed_rows FROM (
 SELECT month_start_date_key,store_key,category_id FROM mart.sales_monthly GROUP BY month_start_date_key,store_key,category_id HAVING COUNT(*)>1) d
UNION ALL SELECT 'duplicate_product_monthly_grain',COUNT_BIG(*) FROM (
 SELECT month_start_date_key,store_key,product_key FROM mart.product_monthly GROUP BY month_start_date_key,store_key,product_key HAVING COUNT(*)>1) d
UNION ALL SELECT 'duplicate_staff_monthly_grain',COUNT_BIG(*) FROM (
 SELECT month_start_date_key,store_key,staff_key FROM mart.staff_monthly GROUP BY month_start_date_key,store_key,staff_key HAVING COUNT(*)>1) d
UNION ALL SELECT 'duplicate_customer_rfm_grain',COUNT_BIG(*) FROM (
 SELECT analysis_date_key,customer_key FROM mart.customer_rfm GROUP BY analysis_date_key,customer_key HAVING COUNT(*)>1) d
UNION ALL SELECT 'duplicate_inventory_risk_grain',COUNT_BIG(*) FROM (
 SELECT snapshot_date_key,store_key,product_key FROM mart.inventory_risk GROUP BY snapshot_date_key,store_key,product_key HAVING COUNT(*)>1) d;

SELECT
 CAST((SELECT SUM(net_amount) FROM dw.fact_sales WHERE is_completed=1) AS DECIMAL(18,4)) warehouse_net_revenue,
 CAST((SELECT SUM(net_revenue) FROM mart.sales_monthly) AS DECIMAL(18,4)) mart_net_revenue,
 CAST((SELECT SUM(net_amount) FROM dw.fact_sales WHERE is_completed=1)-(SELECT SUM(net_revenue) FROM mart.sales_monthly) AS DECIMAL(18,4)) revenue_difference;

SELECT
 (SELECT COUNT(DISTINCT customer_key) FROM dw.fact_sales WHERE is_completed=1) expected_rfm_customers,
 (SELECT COUNT_BIG(*) FROM mart.customer_rfm) actual_rfm_customers,
 (SELECT COUNT(DISTINCT customer_key) FROM dw.fact_sales WHERE is_completed=1)-(SELECT COUNT_BIG(*) FROM mart.customer_rfm) row_difference;

DECLARE @latest_inventory_snapshot_key INT = (
 SELECT MAX(snapshot_date_key) FROM dw.fact_inventory_snapshot
);

SELECT
 @latest_inventory_snapshot_key latest_snapshot_date_key,
 (SELECT COUNT_BIG(*) FROM dw.fact_inventory_snapshot
  WHERE snapshot_date_key=@latest_inventory_snapshot_key) expected_inventory_rows,
 (SELECT COUNT_BIG(*) FROM mart.inventory_risk) actual_inventory_rows,
 (SELECT COUNT_BIG(*) FROM dw.fact_inventory_snapshot
  WHERE snapshot_date_key=@latest_inventory_snapshot_key)
  -(SELECT COUNT_BIG(*) FROM mart.inventory_risk) row_difference;

SELECT segment_name,COUNT(*) customers,SUM(monetary_value) monetary_value
FROM mart.customer_rfm GROUP BY segment_name ORDER BY monetary_value DESC;

SELECT risk_level,COUNT(*) products,SUM(stock_quantity) stock_quantity
FROM mart.inventory_risk GROUP BY risk_level ORDER BY products DESC;

SELECT TOP(10) run_id,pipeline_name,started_at,ended_at,run_status,rows_loaded,error_number,error_message
FROM metadata.etl_run WHERE pipeline_name='mart.usp_refresh_bikestores' ORDER BY run_id DESC;
