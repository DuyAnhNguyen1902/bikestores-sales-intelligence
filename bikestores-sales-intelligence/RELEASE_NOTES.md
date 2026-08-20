# Release Notes — v1.1.0

## Release status

GitHub-ready portfolio release completed on 2026-08-20.

## Validated

- Source-to-mart revenue difference: 0.0000 at four-decimal precision.
- Master pipeline: 4/4 steps successful; 21,969 business rows processed.
- Data Quality: 34 checks; zero ERROR failures; one expected RFM WARN.
- Inventory latest-snapshot mart: 939 expected and 939 actual rows.
- Power BI production catalog: 49 measures with no undefined measure references.
- Python analytics: four unit tests passed and forecasting smoke test completed.
- Release archive: integrity tested after creation.

## Included but not operationally tested

- SQL Server Agent service activation
- Agent job execution and daily schedule enablement
- Power BI `.pbix` binary

The Agent scripts and Power BI build specifications are included. These items
are explicitly disclosed instead of being presented as validated production runs.
