# Power BI Semantic Model

Run `powerbi/00_create_semantic_views.sql`, then connect Power BI Desktop to SQL Server database `BikeStoresDW` in Import mode. Use the dimensional warehouse for flexible slicing and governed analytical outputs for RFM and inventory risk.

Power BI may display schema-qualified objects with a space, for example `dw fact_sales` and `mart vw_dim_date_powerbi`. The supplied DAX measure pack follows these displayed names.

## Load these tables

| Schema | Table | Role |
|---|---|---|
| `mart` | `vw_dim_date_powerbi` | Calendar dimension without the unknown-date row |
| `mart` | `vw_dim_customer_analytics` | Customer dimension enriched with the latest RFM attributes |
| `dw` | `dim_product` | Product, brand and category dimension |
| `dw` | `dim_store` | Store dimension |
| `dw` | `dim_staff` | Staff dimension |
| `dw` | `fact_sales` | Transaction-line sales fact |
| `dw` | `fact_inventory_snapshot` | Inventory snapshot fact |
| `mart` | `inventory_risk` | Inventory risk classification |

Do not load staging tables or operational `BikeStores.sales` / `BikeStores.production` tables into the semantic model.

## Relationships

All relationships use single-direction filtering from dimension to fact.

| From (1) | To (*) | Active |
|---|---|---|
| `vw_dim_date_powerbi[date_key]` | `fact_sales[order_date_key]` | Yes |
| `vw_dim_date_powerbi[date_key]` | `fact_sales[required_date_key]` | No |
| `vw_dim_date_powerbi[date_key]` | `fact_sales[shipped_date_key]` | No |
| `vw_dim_date_powerbi[date_key]` | `fact_inventory_snapshot[snapshot_date_key]` | Yes |
| `vw_dim_date_powerbi[date_key]` | `inventory_risk[snapshot_date_key]` | Yes |
| `vw_dim_customer_analytics[customer_key]` | `fact_sales[customer_key]` | Yes |
| `dim_product[product_key]` | `fact_sales[product_key]` | Yes |
| `dim_product[product_key]` | `fact_inventory_snapshot[product_key]` | Yes |
| `dim_product[product_key]` | `inventory_risk[product_key]` | Yes |
| `dim_store[store_key]` | `fact_sales[store_key]` | Yes |
| `dim_store[store_key]` | `fact_inventory_snapshot[store_key]` | Yes |
| `dim_store[store_key]` | `inventory_risk[store_key]` | Yes |
| `dim_staff[staff_key]` | `fact_sales[staff_key]` | Yes |

Hide surrogate keys, technical timestamps and amount columns used only by measures. Mark `vw_dim_date_powerbi[full_date]` as the model's Date table.

## Model rules

- Use explicit DAX measures; do not expose implicit sums to report authors.
- Format currency measures to two decimals but retain four-decimal storage precision.
- `vw_dim_date_powerbi[year_month]` uses `YYYY-MM`, so ascending text order is chronological.
- Use the active order-date relationship for sales KPIs. Activate required or shipped date only inside a measure with `USERELATIONSHIP`.
- Avoid bidirectional relationships and many-to-many joins.
