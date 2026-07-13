{#- Question dimension (QuestionsDB Phase 2): one row per (survey, question),
    unified across sources whose connectors ship form-definition streams.
    Deduped to the latest definition version per question — connectors
    currently emit only the deployed version, so older submissions fall back
    to the current definition (flagged downstream via definition_version). -#}

{% set def_sources = taf_definition_sources() %}
{{ config(enabled=(def_sources | length > 0)) }}

with unioned as (
    {% for s in def_sources %}
    select * from {{ ref('stg_' ~ s ~ '__questions') }}
    {% if not loop.last %}union all{% endif %}
    {% endfor %}
),

normalized as (
    select
        source_system,
        survey_id,
        survey_version,
        question_order,
        question_path,
        {{ normalize_question_key('question_path') }} as question,
        question_name,
        question_label,
        question_type,
        choice_list,
        required,
        relevance,
        calculation,
        hint
    from unioned
    where question_path is not null
),

deduped as (
    select
        *,
        row_number() over (
            partition by source_system, survey_id, question
            order by survey_version desc
        ) as _rn
    from normalized
)

select
    source_system,
    survey_id,
    survey_version,
    question_order,
    question_path,
    question,
    question_name,
    question_label,
    question_type,
    choice_list,
    required,
    relevance,
    calculation,
    hint
from deduped
where _rn = 1
