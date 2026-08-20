# Project Issue Log

| ID | Phase | Symptom | Root cause | Resolution | Status |
|---|---|---|---|---|---|
| ISSUE-001 | Staging setup | Schema `stg` and procedure were not found | Setup/schema script had not completed before load execution | Added prerequisite checks and schema verification output; reran scripts in numeric order | Resolved |
| ISSUE-002 | Staging reconciliation | Source revenue 6,662,615.24 vs staging revenue 6,662,609.14; difference 6.10 | Net amount was rounded to `DECIMAL(18,2)` for every order line before aggregation | Changed amount storage and calculations to `DECIMAL(18,4)`; source and staging now both equal 6,662,615.2441 with difference 0.0000 | Resolved and validated |
| ISSUE-003 | Architecture | Analytics schemas were initially created inside the OLTP source database | Early implementation used logical schema separation only | Refactored to a separate `BikeStoresDW` database containing `stg`, `dw`, `mart` and `metadata`; warehouse validation passed with zero count, grain and revenue differences | Resolved and validated |
| ISSUE-004 | Power BI DAX | Every RFM segment measure returned the full RFM customer count | The nested `[RFM Customers]` measure applied `segment_name <> BLANK()`, overriding the outer segment filter on the same column | Segment measures now apply `DISTINCTCOUNT(customer_key)` directly under the exact segment filter | Resolved; pending Power BI revalidation |
| ISSUE-005 | Power BI DAX | Months without completed revenue displayed MoM/YoY as `-1.00`, and Matrix totals displayed misleading period comparisons | DAX arithmetic treated a blank current value as zero; period-shift measures also have no useful all-date total | Growth measures now return blank when either comparison value is blank; Matrix guidance filters blank revenue and disables totals | Resolved; pending Power BI revalidation |
| ISSUE-006 | Master pipeline | Data Quality blocked the second inventory-snapshot run: latest warehouse snapshot had 939 rows but `mart.inventory_risk` contained 1,878 | The mart refresh loaded every historical inventory snapshot instead of only the latest snapshot | Filtered the inventory-risk mart to `MAX(snapshot_date_key)` and aligned mart validation to the same declared grain; master run 12 passed all four steps | Resolved and validated |




## Lessons captured

- Row-count equality does not prove financial correctness.
- Financial measures should preserve calculation precision in storage and only be formatted to two decimals at the reporting layer.
- Failed audit records are retained as operational evidence; they are not deleted to make a pipeline appear clean.
- Snapshot facts may retain history while a current-state mart deliberately serves only the latest snapshot; validation must follow the mart's declared grain.
