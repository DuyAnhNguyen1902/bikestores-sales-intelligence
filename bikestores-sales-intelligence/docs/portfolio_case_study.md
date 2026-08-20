# Portfolio Case Study

## Problem

BikeStores operational tables support transactions but are not designed for
governed KPI reporting, historical audit or repeatable analytics. Management
needs consistent sales, product, store, staff and inventory decisions.

## Solution

Built an end-to-end SQL Server analytics platform:

1. Profiled nine OLTP tables and documented nulls, keys and business rules.
2. Created a separate `BikeStoresDW` database with Staging, dimensional
   Warehouse, Data Marts and Metadata schemas.
3. Implemented transactional, idempotent loads with audit logging.
4. Modelled a star schema at order-item and inventory-snapshot grains.
5. Added 34 persistent Data Quality checks with ERROR/WARN severity and a
   production blocking mode.
6. Orchestrated four dependent steps through one fail-fast master procedure.
7. Built a Power BI semantic model with 49 production DAX measures and three
   analytical pages plus Report Guide and hidden QA.
8. Added a backtested Python revenue-forecasting extension with four models,
   unit tests and reproducible outputs.

## Validated results

- Staging: 9,071 rows loaded.
- Master run 12: 21,969 business rows processed, 4/4 steps successful.
- Revenue reconciliation: $6,662,615.2441 across source, staging, warehouse and mart.
- Data Quality: 34 checks, zero blocking failures, one expected RFM warning.
- Inventory mart hotfix: reduced current-state rows from 1,878 to the correct 939
  while preserving snapshot history in the warehouse.
- Python: 4/4 unit tests passed; selected forecast model MAE $52,026.53.

## Engineering decisions

- A separate warehouse database protects the OLTP source from analytics changes.
- Four-decimal storage avoids line-level financial rounding drift.
- Single-direction Power BI relationships prevent ambiguous filtering.
- Failed audit rows remain as evidence instead of being deleted.
- Snapshot history stays in `dw`; the current-state inventory mart serves only
  the latest snapshot.
- ML claims are constrained by observed backtest error and data volume.

## Interview talking points

- Explain why row-count validation did not catch the original $6.10 revenue drift.
- Explain how the quality gate found the multi-snapshot mart grain defect.
- Explain the difference between idempotent rows affected and total table rows.
- Explain why RFM Frequency is invalid for this sample.
- Explain why the forecasting result is a baseline rather than a production SLA.
