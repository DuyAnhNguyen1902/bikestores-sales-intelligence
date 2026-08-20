# Solution Architecture

## Database boundary

| Database | Role | Write policy |
|---|---|---|
| `BikeStores` | Operational source system | Analytics pipeline reads only |
| `BikeStoresDW` | Staging, warehouse, marts and metadata | Pipeline-managed writes |

## Data flow

```mermaid
flowchart LR
    Source["BikeStores OLTP"] --> Staging["BikeStoresDW.stg"]
    Staging --> Warehouse["BikeStoresDW.dw"]
    Warehouse --> Marts["BikeStoresDW.mart"]
    Master["Master pipeline"] --> Staging
    Master --> Warehouse
    Master --> Marts
    Staging --> Quality["Data Quality gate"]
    Warehouse --> Quality
    Marts --> Quality
    Metadata["BikeStoresDW.metadata"] -. audit .-> Master
    Marts --> BI["Power BI"]
    Warehouse --> ML["Python forecasting"]
    Agent["SQL Server Agent scripts"] -. schedule .-> Master
```

## Why use a separate database?

- isolates analytical workloads and objects from the OLTP source;
- prevents accidental reporting writes in the operational database;
- allows independent backup, permissions, deployment and performance tuning;
- gives Power BI a stable governed endpoint;
- mirrors a realistic small-to-medium SQL Server analytics architecture.

For this portfolio project, staging and warehouse use separate schemas inside one analytics database. Creating separate physical databases for staging, warehouse and marts would add operational overhead without meaningful value at the sample data scale.

## Security direction

- ETL identity: read access to `BikeStores`; controlled write access to `BikeStoresDW`.
- BI identity: read access to curated `dw`/`mart` objects only.
- Analysts do not require write access to the OLTP source.

## Operational status

The master procedure and parent/child audit were validated with four successful
steps. SQL Server Agent job creation and safe-activation scripts are included,
but Agent service execution was intentionally not tested in this project run.
