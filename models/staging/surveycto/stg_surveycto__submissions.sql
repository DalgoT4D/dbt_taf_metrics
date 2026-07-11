{{ config(enabled=('surveycto' in var('taf_metrics', {}).get('sources', []))) }}

{#- One warehouse table per SurveyCTO form; envelope: KEY, data (full wide
    record incl. system fields), SubmissionDate, endtime. -#}

{% set tables = taf_source_cfg('surveycto').get('tables', []) %}

with src as (
    {% for tbl in tables %}
    select
        'surveycto' as source_system,
        '{{ tbl }}' as survey_id,
        {{ adapter.quote('KEY') }} as submission_id,
        {{ json_get('data', 'formdef_version') }} as survey_version,
        coalesce(
            {{ json_get('data', 'userid') }},
            {{ json_get('data', 'username') }},
            {{ json_get('data', 'deviceid') }}
        ) as worker_id,
        {{ parse_scto_ts(json_get('data', 'SubmissionDate')) }} as submitted_at,
        {#- gps lives in a form-specific question; extracted in Phase 2 via
            the definition streams (type=geopoint). -#}
        cast(null as {{ dbt.type_float() }}) as latitude,
        cast(null as {{ dbt.type_float() }}) as longitude,
        {{ json_get('data', 'caseid') }} as respondent_id,
        data as answers_json,
        _airbyte_extracted_at as extracted_at
    from {{ taf_relation('surveycto', tbl) }}
    {% if not loop.last %}union all{% endif %}
    {% endfor %}
),

deduped as (
    select
        *,
        row_number() over (
            partition by survey_id, submission_id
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
