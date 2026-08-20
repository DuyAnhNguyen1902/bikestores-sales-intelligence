# Source Profiling Findings

## Profiling run status

| Check group | Status |
|---|---|
| Dataset size and date coverage | Completed |
| Order-status distribution | Completed |
| Annual order coverage | Completed |
| Null profiling | Completed — two expected nullable fields identified |
| Duplicate and referential-integrity checks | Completed — all 14 checks passed |
| Business-rule checks | Completed — all 10 checks passed |
| Revenue baseline reconciliation | Awaiting results |

## Confirmed facts

- The source contains nine analytical tables across `sales` and `production`.
- Order history runs from 2016-01-01 through 2018-12-28.
- There are 1,615 orders and 4,722 order lines.
- There are 1,445 customers, and all 1,445 appear in `sales.orders`.
- There are 321 products, seven categories and nine brands.
- The business operates three stores with ten staff records.
- Completed orders represent 1,445 of 1,615 orders (89.47%).
- Order-item quantities range from 1 to 2.
- Transaction prices range from 89.99 to 11,999.99.
- Discount rates range from 0.05 to 0.20.
- Stock quantities range from 0 to 30, with an average of 14.388711.
- No invalid status, date sequence, quantity, price, discount, stock, shipment or staff/store assignment was detected.
- Customer phone is null for 1,267 of 1,445 customers (87.68%).
- Shipped date is null for 170 of 1,615 orders (10.53%), matching the number of non-completed orders.
- Five duplicate-grain checks and nine relationship-integrity checks all returned zero failures.

## Design implications

1. `fact_sales` will use order-item grain: one row per `order_id + item_id`.
2. Official revenue will filter to status 4; order-status analysis will retain all statuses.
3. Historical price must come from `sales.order_items.list_price`, not `production.products.list_price`.
4. The calendar dimension must cover at least 2016-01-01 through 2018-12-31.
5. Current stock cannot be used to reconstruct historical inventory.
6. The sharp fall in 2018 order volume requires revenue and monthly-coverage validation before an insight is published.
7. Staging transformations will normalise text, decode statuses and create derived measures; they will not overwrite valid source values.
8. Zero stock is a valid analytical condition and will be retained.
9. Missing phone numbers will remain null; the project will not infer or fabricate contact data.
10. `is_shipped_on_time` will remain null for unshipped orders so they are not incorrectly classified as late.

## Open validation items

- Required analytical columns are complete; only optional phone and conditional shipped date contain nulls.
- All tested business grains are unique.
- All tested source relationships are intact.
- Price, quantity, discount and date ranges are verified.
- Establish completed-order revenue totals by year.
