# Data Mart Validation Results

Validation date: 2026-08-20

## Reconciliation

| Check | Expected | Actual | Difference |
|---|---:|---:|---:|
| Warehouse vs mart net revenue | 6,662,615.2441 | 6,662,615.2441 | 0.0000 |
| RFM customers | 1,445 | 1,445 | 0 |
| Inventory rows | 939 | 939 | 0 |

All five mart-grain duplicate checks returned zero failed rows. Corrected mart
run `11` completed with status `SUCCESS` and loaded 5,458 rows. The latest
inventory snapshot `20260820` reconciled at 939 rows.

## RFM output

| Segment | Customers | Monetary value |
|---|---:|---:|
| Champions | 259 | 2,424,111.3804 |
| Loyal | 319 | 663,127.9457 |
| Needs Attention | 289 | 1,357,137.6615 |
| Lost | 578 | 2,218,238.2565 |

The sample currently produces four populated segments. Empty segment labels are valid outcomes of the scoring rules and should not be fabricated in the report.

## Inventory-risk output

| Risk level | Store-product rows | Stock quantity |
|---|---:|---:|
| Critical | 17 | 0 |
| High | 53 | 145 |
| Watch | 120 | 321 |
| Healthy | 749 | 13,045 |

Inventory risk is a historical-demand proxy because the BikeStores source does not contain a true inventory event timestamp.
