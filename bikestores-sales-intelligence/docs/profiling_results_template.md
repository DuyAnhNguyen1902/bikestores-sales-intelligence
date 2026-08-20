# Profiling Results

Complete this file after running the scripts in `sql/01_profiling`.

## Dataset overview

| Metric | Result |
|---|---:|
| Customers | 1,445 |
| Orders | 1,615 |
| Order items | 4,722 |
| Products | 321 |
| Categories | 7 |
| Brands | 9 |
| Stores | 3 |
| Staff | 10 |
| Stock records | 939 |
| Minimum order date | 2016-01-01 |
| Maximum order date | 2018-12-28 |

## Order status distribution

| Status | Orders |
|---|---:|
| Pending | 62 (3.84%) |
| Processing | 63 (3.90%) |
| Rejected | 45 (2.79%) |
| Completed | 1,445 (89.47%) |

## Annual order coverage

| Year | Orders | Unique customers |
|---|---:|---:|
| 2016 | 635 | 625 |
| 2017 | 688 | 684 |
| 2018 | 292 | 270 |

## Data-quality findings

| Check name | Failed rows | Severity | Decision/action |
|---|---:|---|---|
| Invalid order status | 0 | High | No correction required |
| Required date before order date | 0 | High | No correction required |
| Shipped date before order date | 0 | High | No correction required |
| Completed order without shipped date | 0 | High | No correction required |
| Non-positive order-item quantity | 0 | High | No correction required |
| Negative order-item price | 0 | High | No correction required |
| Invalid discount rate | 0 | High | No correction required |
| Negative product price | 0 | Medium | No correction required |
| Negative stock quantity | 0 | High | No correction required |
| Order/staff store mismatch | 0 | High | No correction required |

## Null profile

| Table/field | Null rows | Null rate | Interpretation |
|---|---:|---:|---|
| `sales.customers.phone` | 1,267 | 87.68% | Optional contact field; retain null and do not impute |
| `sales.orders.shipped_date` | 170 | 10.53% | Expected for the 170 non-completed orders |
| Other profiled analytical fields | 0 | 0.00% | Complete |

## Uniqueness and referential integrity

| Check group | Checks | Failed rows |
|---|---:|---:|
| Duplicate business keys/grains | 5 | 0 |
| Broken source relationships | 9 | 0 |

## Value ranges

| Field | Minimum | Maximum | Average |
|---|---:|---:|---:|
| Order-item quantity | 1 | 2 | — |
| Order-item list price | 89.99 | 11,999.99 | — |
| Discount rate | 0.05 | 0.20 | — |
| Stock quantity | 0 | 30 | 14.388711 |

## Source assumptions confirmed

- [x] Status code 4 represents completed orders.
- [x] Transaction price is sourced from `sales.order_items.list_price`.
- [x] Discount is a rate between 0 and 1.
- [x] Inventory is current state, not historical state.
- [ ] No cost/COGS field is available.

## Preliminary observations

- All 1,445 source customers appear in at least one order.
- Completed orders account for 89.47% of all orders; 170 non-completed orders must be excluded from official revenue KPIs.
- Order volume increased from 635 in 2016 to 688 in 2017 (+8.35%).
- Order volume decreased from 688 in 2017 to 292 in 2018 (-57.56%). Revenue must be checked before interpreting this as business decline.
- The 939 stock rows equal 3 stores multiplied by 313 product-store combinations on average, so product coverage by store must be checked before assuming every product is stocked in every store.
- All tested business rules passed. Staging will standardise and enrich source data without silently correcting valid source values.
- Discounts range from 5% to 20%; zero-discount sales do not appear in the source order-item range.
- Stock quantity ranges from 0 to 30, so zero-stock products must remain valid records and be flagged for analysis rather than removed.
- Customer phone is highly incomplete (87.68%). Phone-based contact analysis is not reliable and missing values must not be fabricated.
- The 170 null `shipped_date` values equal the 170 non-completed orders. This is expected conditional missingness, not a data-quality failure.
- All tested primary/composite grains are unique and all tested source relationships are intact.
