# Power BI Measure Catalog — Final Production Scope

This final pack contains **49 measures** used by the three analytical pages and
the hidden QA page. Legacy RFM, inventory and unused role-playing-date measures
were removed from the Power BI production pack. Their SQL warehouse/mart logic
remains in the project for data-engineering demonstration and future extension.

## Display folders

| Folder | Measures | Purpose |
|---|---:|---|
| `01 Sales Core` | 12 | Revenue, orders, customers, pricing and contribution |
| `02 Shipping` | 3 | Shipment and on-time performance |
| `03 Time Intelligence` | 11 | MoM, YoY, YTD and selection-aware card helpers |
| `04 Product & Category` | 15 | Units, ASP and discount period comparison helpers |
| `05 Store & Staff` | 8 | Active staff, productivity, top staff and conditional formatting |

## Baseline validation

With no slicers applied:

| Measure | Expected result |
|---|---:|
| `Total Orders` | 1,615 |
| `Completed Orders` | 1,445 |
| `Net Revenue` | 6,662,615.24 |
| `Average Order Value` | 4,610.81 |
| `Unique Customers` | 1,445 |
| `Completion Rate` | 89.47% |
| `MoM Revenue Growth Card` | 84.42% |
| `Active Staff` | Staff with at least one completed order in current context |
| `Orders per Active Staff` | Completed Orders / Active Staff |

## Formatting

- Currency: revenue, discount amount, AOV, ASP and revenue-per-staff measures.
- Percentage: rates, contribution, growth and staff variance measures.
- Whole number: orders, units, customers and active staff.
- Text: all measures ending in `Label` or `Name`.
- Color helpers return HEX strings and must be applied through conditional
  formatting using **Format style = Field value**.

`Latest Visible Sales Date` selects the latest completed sale inside the current
date selection while respecting Store, Category, Brand and Staff filters. KPI
comparison labels therefore update when the user selects another year or month.

For the Time Intelligence QA matrix, put `year_month` on rows; add Net Revenue,
Previous Month Revenue, MoM Revenue Growth, Previous Year Revenue and YoY Revenue
Growth; filter `Net Revenue is not blank`; disable the grand total.
