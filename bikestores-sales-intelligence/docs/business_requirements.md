# Business Requirements Document

## 1. Project

**Name:** BikeStores Sales Intelligence & Customer Analytics  
**Purpose:** Build a governed analytical system that supports data-driven decisions across sales, product, inventory, customer, store, and staff operations.

## 2. Stakeholders

| Stakeholder | Decisions supported |
|---|---|
| Executive management | Revenue trend, growth and overall performance |
| Sales manager | Store and staff performance |
| Product manager | Product, brand and category prioritisation |
| Inventory manager | Replenishment of high-demand, low-stock products |
| CRM/Marketing | Customer value, loyalty and reactivation |
| Data analyst | Consistent KPI definitions, reporting and insights |

## 3. Business questions

### Executive performance

1. How are net revenue, completed orders, units sold and AOV changing over time?
2. What are month-over-month and year-over-year growth rates?
3. Which stores contribute most to total revenue?

### Product and inventory

4. Which products, brands and categories generate the most revenue and units?
5. Which products contribute to the first 80% of revenue?
6. Which high-demand products have low current stock?
7. Is higher discount associated with higher sales volume?

### Customer

8. How many customers have completed purchases?
9. What percentage of customers purchase more than once?
10. Which customers generate the most lifetime revenue?
11. How can customers be segmented using Recency, Frequency and Monetary value?

### Store and staff

12. Which stores and staff members generate the most revenue?
13. What are their completed-order rates and AOV values?
14. What percentage of shipped orders are delivered on time?

## 4. Scope

### Included

- Source data in the BikeStores database.
- Historical orders available in the sample dataset.
- Completed-order sales analysis.
- Product, brand, category, store and staff performance.
- Current inventory analysis.
- Customer RFM analysis and basic clustering.
- SQL Server data warehouse and analytical marts.
- Power BI dashboard and documented DAX measures.

### Excluded

- Profit and margin: no product-cost/COGS field exists.
- Return rate: no return transaction data exists.
- Marketing campaign attribution: no campaign or channel data exists.
- Historical stock trend before snapshot collection begins.
- Production-grade demand forecasting: the sample history is limited.

## 5. Business rules

| Rule ID | Definition |
|---|---|
| BR-01 | Official sales KPIs include only orders with `order_status = 4`. |
| BR-02 | Gross revenue equals `quantity * list_price`. |
| BR-03 | Discount amount equals `quantity * list_price * discount`. |
| BR-04 | Net revenue equals `quantity * list_price * (1 - discount)`. |
| BR-05 | A completed order is counted once using distinct `order_id`. |
| BR-06 | A repeat customer has at least two completed orders. |
| BR-07 | An on-time shipment has `shipped_date <= required_date`. |
| BR-08 | Inventory represents current quantity by product and store, not historical stock. |
| BR-09 | Revenue and quantity use order-item values, not the current product catalogue price. |

## 6. Acceptance criteria

- Source totals are reconciled with the warehouse.
- Every KPI has one documented definition and one owner.
- Dimensions have unique business keys.
- Facts have a declared grain and no duplicate grain keys.
- Power BI measures use the documented KPI definitions.
- Data-quality failures are queryable and traceable to a pipeline run.
- Dashboard pages answer the prioritised business questions.

