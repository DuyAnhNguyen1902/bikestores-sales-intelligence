# Dimensional Model

## Design goal

The `dw` schema inside the separate `BikeStoresDW` database converts staged BikeStores data into a Power BI-friendly star schema. Surrogate keys isolate reporting from operational keys, while business keys remain available for traceability. Power BI connects to `BikeStoresDW`, not the OLTP database.

```mermaid
flowchart TD
    Date[dim_date] --> Sales[fact_sales]
    Customer[dim_customer] --> Sales
    Product[dim_product] --> Sales
    Store[dim_store] --> Sales
    Staff[dim_staff] --> Sales
    Date --> Inventory[fact_inventory_snapshot]
    Product --> Inventory
    Store --> Inventory
```

## Facts and grain

| Fact | Declared grain | Load behaviour |
|---|---|---|
| `dw.fact_sales` | One order item: `order_id + item_id` | Transactional full refresh from staging |
| `dw.fact_inventory_snapshot` | One product at one store on one snapshot date | Daily upsert; preserves prior snapshot dates |

`fact_sales` retains all order statuses. Official sales measures apply `is_completed = 1`.

## Dimensions

| Dimension | Business key | Notes |
|---|---|---|
| `dw.dim_date` | `full_date` | Role-playing dimension for order, required, shipped and snapshot dates |
| `dw.dim_customer` | `customer_id` | Type 1 attributes; includes `has_phone` without imputing phone |
| `dw.dim_product` | `product_id` | Flattens brand and category into one Power BI dimension |
| `dw.dim_store` | `store_id` | Store contact and geography |
| `dw.dim_staff` | `staff_id` | Staff, manager and current store attributes |

## Date handling

- `date_key` uses `YYYYMMDD` integer format.
- Date key `0` is the Unknown/Not Applicable member.
- Unshipped orders use `shipped_date_key = 0`.
- The calendar extends through the end of the latest inventory snapshot year.

## Financial precision

Fact monetary columns use `DECIMAL(18,4)`. Currency is formatted to two decimals in Power BI, not rounded during warehouse loading.

## Slowly changing dimensions

The initial project applies Type 1 updates because the sample source does not provide reliable change timestamps or historical attribute versions. Existing dimension rows are updated in place; new business keys receive new surrogate keys.

## Inventory history

The source stock table is current state only. The warehouse does not fabricate historical inventory. Each pipeline day creates or updates that day's snapshot, allowing history to accumulate only from the first project run onward.
