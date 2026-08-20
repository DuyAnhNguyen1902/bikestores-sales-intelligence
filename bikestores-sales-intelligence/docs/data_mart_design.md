# Data Mart Design

The `mart` schema provides report-ready tables for Power BI and introductory analytics. Each table has an explicit grain and is rebuilt transactionally from the validated `dw` layer.

| Mart | Grain | Dashboard use |
|---|---|---|
| `mart.sales_monthly` | Month, store, category | Executive sales trends and category mix |
| `mart.product_monthly` | Month, store, product | Product ranking, units, revenue and discounts |
| `mart.staff_monthly` | Month, store, staff | Staff and store performance |
| `mart.customer_rfm` | Customer at analysis date | Customer value and segmentation |
| `mart.inventory_risk` | Latest snapshot date, store, product | Current stock status with historical-demand proxy |

## RFM reference date

The RFM analysis date is one day after the latest completed order in the dataset, not the current system date. This prevents every historical BikeStores customer from being incorrectly classified as inactive merely because the sample ends in 2018.

## Inventory limitation

The warehouse retains daily inventory snapshots. The report-ready
`mart.inventory_risk` table intentionally contains only the latest snapshot so
each store-product appears once in the current operational view. Inventory risk
compares that latest stock with all completed historical sales as a demand proxy.
It demonstrates the analytical method but must not be presented as a real-time
replenishment recommendation. Production tracking would use a recent demand
window and source-controlled capture timestamps.

## Financial precision

All mart monetary values retain `DECIMAL(18,4)` precision. Power BI formats currency to two decimals.
