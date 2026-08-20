# KPI Dictionary

All revenue KPIs use completed orders unless explicitly stated otherwise.

| KPI | Definition | SQL logic | Grain/filter |
|---|---|---|---|
| Gross Revenue | Sales value before discount | `SUM(quantity * list_price)` | Completed orders |
| Discount Amount | Total discount granted | `SUM(quantity * list_price * discount)` | Completed orders |
| Net Revenue | Sales value after discount | `SUM(quantity * list_price * (1-discount))` | Completed orders |
| Completed Orders | Number of completed orders | `COUNT(DISTINCT order_id)` | `order_status = 4` |
| Units Sold | Number of units sold | `SUM(quantity)` | Completed orders |
| Average Order Value | Average net revenue per completed order | `Net Revenue / Completed Orders` | Completed orders |
| Average Selling Price | Average net revenue per unit | `Net Revenue / Units Sold` | Completed orders |
| Unique Customers | Customers with at least one completed order | `COUNT(DISTINCT customer_id)` | Completed orders |
| Repeat Customers | Customers with at least two completed orders | Customer completed order count `>= 2` | Customer grain |
| Repeat Customer Rate | Share of purchasing customers who repeat | `Repeat Customers / Unique Customers` | Customer grain |
| Completion Rate | Share of orders completed | `Completed Orders / Total Orders` | Order grain |
| On-time Shipping Rate | Share of shipped orders meeting required date | `On-time Shipped Orders / Shipped Orders` | `shipped_date IS NOT NULL` |
| Revenue Contribution | Entity share of net revenue | `Entity Net Revenue / Total Net Revenue` | Product/category/store/staff |
| MoM Growth | Change from previous month | `(Current - Previous) / Previous` | Calendar month |
| YoY Growth | Change from same period last year | `(Current - Prior Year) / Prior Year` | Comparable period |

## Null and divide-by-zero policy

- Use `NULLIF(denominator, 0)` in SQL ratios.
- Return `NULL`, not zero, when a comparison period does not exist.
- Power BI displays an em dash for an unavailable comparison.

