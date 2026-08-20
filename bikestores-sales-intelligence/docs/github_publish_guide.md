# GitHub Publishing Guide

## Before publishing

1. Add your final `.pbix` or `.pbit` file only if it contains no credentials.
2. Export full-page dashboard screenshots to `docs/images/`.
3. Confirm `.env` and temporary Power BI files are ignored.
4. Run Python tests and the sample forecasting smoke test.
5. Do not claim SQL Server Agent was operationally validated; its creation
   scripts exist, but service activation/testing was intentionally skipped.

## Create the repository

```bash
git init
git branch -M main
git add .
git commit -m "feat: publish BikeStores sales intelligence platform"
git remote add origin https://github.com/YOUR_USERNAME/bikestores-sales-intelligence.git
git push -u origin main
```

## Recommended GitHub description

> End-to-end SQL Server analytics engineering project with staging, star schema,
> marts, 34 data-quality checks, master orchestration, Power BI and backtested
> Python revenue forecasting.

## Suggested topics

`data-engineering`, `sql-server`, `data-warehouse`, `power-bi`, `dax`,
`data-quality`, `etl`, `dimensional-modeling`, `python`, `machine-learning`
