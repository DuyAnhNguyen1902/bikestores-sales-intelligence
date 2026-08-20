# Staging Layer Design

## Purpose

The `stg` schema in the separate `BikeStoresDW` database provides a stable analytical contract between the `BikeStores` OLTP database and the dimensional warehouse. Source tables are accessed with three-part names such as `BikeStores.sales.orders`; no analytics table is created in the source database.

The source passed all tested business rules. Therefore, the staging layer does not invent repairs. It performs controlled transformations only:

- trims text fields;
- standardises email and state casing;
- decodes operational status codes;
- creates reusable sales measures;
- adds load metadata;
- preserves all order statuses;
- records each load in `metadata.etl_run`.

The source null profile drives two explicit decisions:

- 1,267 missing customer phone numbers are retained as null and never imputed;
- 170 missing shipment dates remain null because those orders are not completed.

## Load strategy

The initial sample project uses a transactional full refresh because the source contains only 9,071 rows across nine tables and has no reliable `updated_at` column.

```text
Start audit run
    -> Begin transaction
    -> Truncate staging tables
    -> Load 9 staging tables
    -> Commit transaction
    -> Mark audit run SUCCESS
```

If any statement fails, SQL Server rolls back the full load and records a `FAILED` audit result.

## Staging tables

| Table | Grain | Main enrichments |
|---|---|---|
| `stg.customers` | One customer | Clean full name, lowercase email, uppercase state |
| `stg.orders` | One order | Status name, completed flag, on-time shipment flag |
| `stg.order_items` | One order line | Gross, discount and net amounts |
| `stg.stores` | One store | Trimmed contact and address fields |
| `stg.staffs` | One staff member | Full name, active flag, reporting hierarchy keys |
| `stg.products` | One product | Standardised product attributes and current price |
| `stg.categories` | One category | Trimmed category name |
| `stg.brands` | One brand | Trimmed brand name |
| `stg.stocks` | One product/store | Current stock and out-of-stock flag |

## Important rules

- `stg.orders` retains Pending, Processing, Rejected and Completed records.
- Official revenue is filtered later using `is_completed = 1`.
- `is_shipped_on_time` is null for unshipped orders.
- `order_items.list_price` is retained as the historical transaction price.
- Product catalogue price remains a separate attribute.
- Stock rows with quantity zero are retained.
- Monetary calculations are stored as `DECIMAL(18,4)` to preserve exact line-level discount calculations. Reports may format currency to two decimals, but storage and reconciliation retain four.
