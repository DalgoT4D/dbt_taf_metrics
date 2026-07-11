# Integration tests

Planned harness (next step): a thin dbt project that installs the package via
`local` path, seeds fixture data shaped exactly like each connector's raw
output (Kobo/SCTO/CommCare `{id, cursor, data JSON}` envelopes; Glific/Turn
export tables), runs `dbt build`, and asserts metric outputs against
hand-computed expectations — on both Postgres (docker) and BigQuery (CI
service account), mirroring the dbt CI template in `dbt_starter`.

Fixture sources:
- Kobo: shape verified against `dbt_shri` raw tables
- SurveyCTO: shape verified against `dbt_stir` sources + rtv-questionsdb
- CommCare: shape from `source-commcare` `base_schema()` + commcare-silver notebook
- Glific: `bigquery_schema.ex` (glific/glific)
- Turn: official Turn.io data dictionary
