{#- Multi-select answers exploded to one row per selected choice, with the
    choice label decoded. select_multiple answers are stored space-separated
    at the (submission x question) grain in survey_answers (per design
    decision); this view provides the per-choice grain for analysis. -#}

{% set def_sources = taf_definition_sources() %}
{{ config(enabled=(def_sources | length > 0)) }}

with multi as (
    select
        source_system,
        survey_id,
        survey_version,
        submission_id,
        question_path,
        question,
        answer,
        choice_list,
        worker_id,
        submitted_at
    from {{ ref('survey_answers') }}
    where question_type in ('select_multiple', 'select_all_that_apply')
)

select
    m.source_system,
    m.survey_id,
    m.survey_version,
    m.submission_id,
    m.question_path,
    m.question,
    choice_value,
    c.label as choice_label,
    m.worker_id,
    m.submitted_at
from multi m
{% if target.type == 'bigquery' %}
cross join unnest(split(m.answer, ' ')) as choice_value
{% else %}
cross join lateral unnest(string_to_array(m.answer, ' ')) as t(choice_value)
{% endif %}
left join {{ ref('survey_choices') }} c
    on c.source_system = m.source_system
   and c.survey_id = m.survey_id
   and c.choice_list = m.choice_list
   and c.value = choice_value
where choice_value != ''
