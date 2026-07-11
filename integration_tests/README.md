# Integration tests

A thin dbt project that installs the package from `../`, builds it against
fixture data shaped exactly like real connector output, and asserts metric
values against hand-computed expectations.

## Postgres (survey sources) — runs in CI

```bash
psql -h localhost -U taf -d taf_test -f fixtures/postgres_fixtures.sql
dbt deps --profiles-dir .
dbt build --profiles-dir .
psql -h localhost -U taf -d taf_test -f fixtures/postgres_assertions.sql
```

Connection is env-var driven: `TAF_PG_HOST/PORT/USER/PASSWORD/DB`
(defaults match the GitHub Actions service container).

What the fixtures deliberately exercise:
- Kobo group-path question keys (`group_a/hh_size`) and null `_geolocation`
- duplicate Airbyte extracts of the same submission (dedupe keeps the latest)
- SurveyCTO `"Jul 1, 2026 10:15:00 AM"` timestamps and `caseid` linkage
- CommCare nested `form` melt, `case.@case_id`, and Formplayer filtering
- rolling WAW/MAW window math on the date spine

Fixture shapes verified against: `dbt_shri` raw tables (Kobo), `dbt_stir`
sources + rtv-questionsdb (SCTO), `source-commcare` `base_schema()` +
the commcare-silver notebook (CommCare).

## BigQuery (chat sources) — TODO

Same pattern with `dbt-bigquery`, `sources: [glific, turn]`, and fixture
tables per the Glific `bigquery_schema.ex` and Turn.io data-dictionary
schemas. Needs a CI service account + dataset; wire into the commented job
in `.github/workflows/ci.yml`.
