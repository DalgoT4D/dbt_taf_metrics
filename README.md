# dbt_taf_metrics

Standardized survey and chat metrics for the [Dalgo](https://dalgo.org) platform,
implementing The Agency Fund's standardized-metrics spec via the QuestionsDB
approach.

**Survey sources** (QuestionsDB long format — one row per submission × question):
SurveyCTO, CommCare, KoboToolbox, as synced by Dalgo's custom Airbyte connectors
(raw envelope `{id, cursor, data JSON}`, one table per form).

**Chat sources** (one row per message): Glific and Turn.io native BigQuery
exports. Per design decision, chat transforms run *in the export location* — the
chat models require a BigQuery target pointed at the export's project and
materialize into a `taf_metrics` dataset next to the export dataset.

## Layers

| Layer | Models | Grain |
|---|---|---|
| staging | `stg_<source>__*` | source-shaped, deduped, typed |
| silver | `survey_answers`, `survey_submissions`, `survey_workers` / `messages`, `contacts`, `contact_properties` | QuestionsDB / chat-transaction |
| metrics | `metrics_survey_activity`, `metrics_survey_quality`, `metrics_survey_versions`, `metrics_chat_activity`, `metrics_chat_retention`, `metrics_chat_volume` | per-day (spec metrics: DAW/WAW/MAW, DAU/WAU/MAU rolling, retention, quality) |

## Installation

In the org's dbt project `packages.yml`:

```yaml
packages:
  - git: "https://github.com/DalgoT4D/dbt_taf_metrics.git"
    revision: v0.1.0
```

## Configuration

Everything is driven by the `taf_metrics` var in the org project's
`dbt_project.yml`. Only configured sources compile; everything else is disabled.

```yaml
vars:
  taf_metrics:
    sources: [kobotoolbox, glific]        # any of: surveycto, kobotoolbox, commcare, glific, turn
    kobotoolbox:
      schema: staging                     # where Airbyte lands the form tables
      tables: [enrollment, daily_issue_form]
      definitions_table: asset_contents   # connector >= 0.4.0; enables question
                                          # labels + choice decoding (Phase 2)
      form_map:                           # only needed when a form's display name
        enrollment: aBcDeF123             # doesn't normalize to its table name;
                                          # {table_name: asset_uid}
    glific:
      database: my-gcp-project            # BigQuery project of the Glific export
      schema: glific_export               # export dataset
    user_properties: [language, district] # contact properties to cut chat metrics by
    pii_salt: "org-specific-secret"       # keyed hash salt (set via env_var() ideally)
    mask_pii: true                        # default true; hashes phone-number ids
```

### PII

Phone-number identifiers are normalized (strip `whatsapp:` prefix, non-digits,
international `00` prefix) and then hashed with an org-level salt
(`hash_pii()` macro). Normalization happens *before* hashing so hashed
`user_id`s still join across `messages` ↔ `contacts` ↔ `contact_properties`,
and across Glific ↔ Turn for the same person. Raw numbers are never selected
into silver or metrics models.

## Warehouse support

- Survey models: PostgreSQL and BigQuery (adapter-dispatched `melt_json`).
- Chat models: BigQuery only (they run inside the Glific/Turn export project).

## Question definitions (Phase 2)

With a definition stream configured (`definitions_table`), the package builds
`survey_questions` + `survey_choices` dims and enriches `survey_answers` with
`question_label`, `question_type`, `choice_list`, `question_order`,
`answer_label` (decoded choice), and `definition_version`. Multi-select
answers additionally explode to one-row-per-choice in `survey_answer_choices`.
Without definitions those columns are emitted as nulls — the schema is stable
either way, and the spec metrics never require them.

Supported today: KoboToolbox (`asset_contents` stream, connector >= 0.4.0).
SurveyCTO (`form_definitions`) and CommCare (`application_questions`) join the
`taf_definition_sources` list as their connector streams land.

## Known v1 limitations

- CommCare: nested form groups are melted one level deep (nested objects emit
  as JSON strings); recursive descent lands with the Phase-2 definition streams.
- Kobo definitions cover only the currently deployed form version; submissions
  made under older versions fall back to the current definition
  (`definition_version` exposes what was joined).
- Sources are referenced by schema/table vars rather than dbt `source()`
  entries (form tables are dynamic per org), so source freshness isn't tracked.
