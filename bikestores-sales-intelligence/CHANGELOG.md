# Changelog

## v1.1 — GitHub-ready portfolio release

- Added backtested Python monthly revenue forecasting with four candidate models.
- Added four unit tests, versioned outputs and GitHub Actions CI.
- Added business insights, portfolio case study and GitHub publishing guide.
- Added MIT license, contribution and security guidance.
- Added SQLCMD core deployment entry point.
- Rewrote the README around validated outcomes, architecture and limitations.
- Added SQL Server Agent creation scripts; operational Agent testing remains skipped.

## v1.0 — Final portfolio package

- Completed staging, dimensional warehouse and analytical marts.
- Added persistent Data Quality Framework with 34 cross-layer checks.
- Finalized Power BI scope: Report Guide plus three analytical pages and hidden QA.
- Consolidated the Power BI pack to 49 production measures.
- Added selection-aware KPI comparison measures and HEX color helpers.
- Added date calculated columns for a correctly sorted month axis.
- Removed unused RFM, inventory and inactive-date measures from the production
  report pack while preserving underlying SQL marts for future extensions.
- Documented the RFM Frequency limitation as a non-blocking quality warning.
- Fixed the inventory-risk mart to publish only the latest warehouse snapshot
  after the master quality gate exposed multi-day snapshot duplication.
