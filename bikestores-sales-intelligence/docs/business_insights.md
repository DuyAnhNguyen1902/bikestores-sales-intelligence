# Business Insights and Recommended Actions

## Executive summary

- Completed-order Net Revenue is **$6,662,615.2441** from **1,445 completed
  orders** and **1,445 purchasing customers**.
- The order completion rate is **89.47%**; 170 of 1,615 orders are not completed.
- Revenue increased from **$2.37M in 2016** to **$3.35M in 2017**, approximately
  **41.05% year over year**.
- January 2018 is the highest observed month at **$381.43K**; February 2016 is
  the lowest at **$148.51K**.
- March 2018 revenue grew **84.42% month over month**, following a weak February.

## Inventory

- The latest snapshot contains **939 store-product rows** and **13,511 units**.
- **17 Critical** and **53 High** rows represent 70 at-risk combinations, or
  **7.45%** of the latest inventory grain.
- The Critical group has zero stock but positive historical demand and should be
  prioritized for replenishment review.

Recommended action: review Critical items first, then High items with historical
sales above the store average. Inventory risk is a historical-demand proxy, not
a live replenishment forecast.

## Customer analytics limitation

Every purchasing customer has exactly one completed order. Frequency therefore
has one distinct value and cannot meaningfully separate customer loyalty. The
project retains the RFM mart as a modelling demonstration but records the issue
as a Data Quality warning and excludes RFM visuals from the final production
dashboard.

Recommended action: collect multiple-order history or customer interaction data
before deploying retention or loyalty segmentation.

## Forecasting

The seasonal-trend regression achieved the lowest six-month holdout MAE:

- MAE: **$52,026.53**
- RMSE: **$66,496.39**
- MAPE: **21.07%**
- Three-month directional forecast: **$1.01M combined**

Recommended action: treat this as a planning baseline. The error and wide
heuristic uncertainty band are material because only 27 monthly observations
exist. Refit and track error after every new monthly load.
