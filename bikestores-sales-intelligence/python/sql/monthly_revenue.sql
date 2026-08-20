SELECT
    DATEFROMPARTS(d.calendar_year, d.month_number, 1) AS month_start,
    CAST(SUM(f.net_amount) AS DECIMAL(18,4)) AS net_revenue
FROM dw.fact_sales f
JOIN dw.dim_date d ON d.date_key = f.order_date_key
WHERE f.is_completed = 1
GROUP BY d.calendar_year, d.month_number
ORDER BY month_start;
