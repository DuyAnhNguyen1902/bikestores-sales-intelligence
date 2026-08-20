# Contributing

## Development workflow

1. Create a feature branch from `main`.
2. Never commit `.env`, passwords, connection strings or `.pbix~` files.
3. Keep SQL scripts idempotent where practical and preserve failed audit rows.
4. Add or update validation when changing a table grain or business rule.
5. Run the Python checks before opening a pull request:

```bash
pip install -e .
python -m unittest discover -s python/tests -v
python -m bikestores_analytics.cli --source sample --output-dir /tmp/forecast
```

## Commit examples

- `feat: add latest-snapshot inventory mart`
- `fix: preserve four-decimal revenue precision`
- `test: add monthly continuity validation`
- `docs: add master pipeline run evidence`
