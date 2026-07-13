{#- Choice-list dimension: decodes coded answers into human-readable labels.
    One row per (survey, choice_list, value), latest definition version. -#}

{% set def_sources = taf_definition_sources() %}
{{ config(enabled=(def_sources | length > 0)) }}

with unioned as (
    {% for s in def_sources %}
    select * from {{ ref('stg_' ~ s ~ '__choices') }}
    {% if not loop.last %}union all{% endif %}
    {% endfor %}
),

deduped as (
    select
        *,
        row_number() over (
            partition by source_system, survey_id, choice_list, value
            order by survey_version desc
        ) as _rn
    from unioned
    where value is not null
)

select
    source_system,
    survey_id,
    survey_version,
    choice_list,
    value,
    label
from deduped
where _rn = 1
