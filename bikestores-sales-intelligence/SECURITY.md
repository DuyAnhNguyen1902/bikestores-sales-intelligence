# Security Policy

- Keep SQL Server credentials in environment variables only.
- Commit `.env.example`, never commit `.env`.
- Use a least-privilege SQL login for analytical extraction.
- Restrict write permissions on `BikeStoresDW` orchestration procedures.
- Do not publish production server names, customer PII or SQL Agent service credentials.
- Rotate any credential immediately if it is accidentally committed.

This repository uses synthetic/sample BikeStores data and contains no real
customer data.
