# Final Power BI Dashboard Specification

## Page 00 — Report Guide

- Title: `BikeStores Sales Intelligence`; subtitle: `Report Guide`.
- Objective: support revenue, product/category and store/staff decisions using
  completed BikeStores orders.
- Scope: sales dates 2016-01-01 to 2018-03-31; USD; completed orders define
  official revenue.
- Navigation buttons: Executive Overview, Product & Category, Store & Staff.
- Keep this page simple; no analytical charts or operational slicers.

## Page 01 — Executive Overview

- Slicers: Year, Store, Category, Brand.
- Cards: Net Revenue + latest MoM; Completed Orders + Completion Rate; Average
  Order Value + Unique Customers.
- Line: Net Revenue by `Month Year Label`.
- Horizontal bar: Net Revenue by Store.

## Page 02 — Product & Category Analysis

- Same synchronized global slicers.
- Cards: Units Sold, Average Selling Price, Effective Discount Rate and
  `Revenue Contribution %`.
- Reference labels use the selection-aware Units, ASP and Discount measures.
- Ranked product/category charts and a product detail table.

## Page 03 — Store & Staff Performance

- Same synchronized global slicers.
- Cards: Active Staff, Orders per Active Staff, Revenue per Active Staff and
  On-time Shipping Rate.
- Ranked staff bar and Store > Staff matrix.
- Use `Top Staff Label`; do not use raw Top Staff Revenue as descriptive text.
- Conditional formatting: `Staff Performance Color`.

## Hidden QA page

- Baseline KPI table, Time Intelligence matrix and relationship/filter checks.
- Hide before publishing; retain for maintenance.

## Global visual standard

- 16:9; navy/blue; white text; green positive, red negative, amber warning.
- Synchronize slicers across pages 01–03.
- Use single-direction dimension-to-fact relationships.
- Report Guide buttons use Page navigation, not bookmarks.
- Currency USD; percentages two decimals; technical fields hidden.
