{{ config(enabled=('commcare' in var('taf_metrics', {}).get('sources', []))) }}

{#- One warehouse table per CommCare form (stream named from the form's
    English name); envelope: id, indexed_on, data (full form-API JSON).
    Filters mirror the commcare-silver reference notebook: drop Formplayer
    (web-preview) submissions and edited/system forms. -#}

{% set tables = taf_source_cfg('commcare').get('tables', []) %}

with src as (
    {% for tbl in tables %}
    select
        'commcare' as source_system,
        {{ json_get('data', 'form', '@xmlns') }} as survey_id,
        cast(id as {{ dbt.type_string() }}) as submission_id,
        coalesce(
            {{ json_get('data', 'build_id') }},
            {{ json_get('data', 'form', '@version') }}
        ) as survey_version,
        {{ json_get('data', 'form', 'meta', 'userID') }} as worker_id,
        cast({{ json_get('data', 'received_on') }} as {{ dbt.type_timestamp() }}) as submitted_at,
        {#- meta.geo_point when captured; question-level gps handled in Phase 2 -#}
        cast(null as {{ dbt.type_float() }}) as latitude,
        cast(null as {{ dbt.type_float() }}) as longitude,
        {{ json_get('data', 'form', 'case', '@case_id') }} as respondent_id,
        {{ json_get_obj('data', 'form') }} as answers_json,
        _airbyte_extracted_at as extracted_at
    from {{ taf_relation('commcare', tbl) }}
    where coalesce({{ json_get('data', 'metadata', 'deviceID') }}, '') not like 'Formplayer%'
      and coalesce({{ json_get('data', 'form', 'meta', 'appVersion') }}, '') not like 'Formplayer%'
      and {{ json_get('data', 'edited_on') }} is null
    {% if not loop.last %}union all{% endif %}
    {% endfor %}
),

deduped as (
    select
        *,
        row_number() over (
            partition by submission_id
            order by extracted_at desc
        ) as _rn
    from src
)

select
    source_system,
    survey_id,
    survey_version,
    submission_id,
    worker_id,
    submitted_at,
    latitude,
    longitude,
    respondent_id,
    answers_json
from deduped
where _rn = 1
