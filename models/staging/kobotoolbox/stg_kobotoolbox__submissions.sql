{{ config(enabled=('kobotoolbox' in var('taf_metrics', {}).get('sources', []))) }}

{#- One warehouse table per Kobo form; envelope: _id, data (submission JSON,
    keys are full group/question paths), _submission_time, endtime, end. -#}

{% set tables = taf_source_cfg('kobotoolbox').get('tables', []) %}

with src as (
    {% for tbl in tables %}
    select
        'kobotoolbox' as source_system,
        '{{ tbl }}' as survey_id,
        coalesce(
            {{ json_get('data', '_uuid') }},
            cast(_id as {{ dbt.type_string() }})
        ) as submission_id,
        {{ json_get('data', '__version__') }} as survey_version,
        {{ json_get('data', '_submitted_by') }} as worker_id,
        cast(_submission_time as {{ dbt.type_timestamp() }}) as submitted_at,
        cast({{ json_get_idx('data', '_geolocation', 0) }} as {{ dbt.type_float() }}) as latitude,
        cast({{ json_get_idx('data', '_geolocation', 1) }} as {{ dbt.type_float() }}) as longitude,
        cast(null as {{ dbt.type_string() }}) as respondent_id,
        data as answers_json,
        _airbyte_extracted_at as extracted_at
    from {{ taf_relation('kobotoolbox', tbl) }}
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
