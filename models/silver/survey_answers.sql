{#- QuestionsDB: one row per (submission x question), unified across survey
    sources. Phase 2 adds question_label / question_type / answer_label via
    the connector definition streams. -#}

{% set enabled_sources = var('taf_metrics', {}).get('sources', []) %}
{% set survey_sources = [] %}
{% for s in ['surveycto', 'kobotoolbox', 'commcare'] %}
  {% if s in enabled_sources %}{% do survey_sources.append(s) %}{% endif %}
{% endfor %}

{{ config(enabled=(survey_sources | length > 0)) }}

{% set id_cols = ['source_system', 'survey_id', 'survey_version', 'submission_id',
                  'worker_id', 'submitted_at', 'latitude', 'longitude', 'respondent_id'] %}

with
{% for s in survey_sources %}
melted_{{ s }} as (
    {{ melt_json(ref('stg_' ~ s ~ '__submissions'), id_cols, 'answers_json', taf_exclude_keys(s)) }}
),
{% endfor %}

unioned as (
    {% for s in survey_sources %}
    select * from melted_{{ s }}
    {% if not loop.last %}union all{% endif %}
    {% endfor %}
),

base as (
    select
        source_system,
        survey_id,
        survey_version,
        submission_id,
        question_key as question_path,
        {{ normalize_question_key('question_key') }} as question,
        answer,
        worker_id,
        submitted_at,
        latitude,
        longitude,
        respondent_id
    from unioned
    where answer is not null
      and answer != ''
)

{#- Phase 2: enrich with question metadata + decoded choice labels when a
    source's form-definition stream is configured. Columns are always
    emitted (null without definitions) so the schema is stable. -#}
{% set def_sources = taf_definition_sources() %}
{% if def_sources %}
select
    base.*,
    q.question_label,
    q.question_type,
    q.choice_list,
    q.question_order,
    c.label as answer_label,
    q.survey_version as definition_version
from base
left join {{ ref('survey_questions') }} q
    on q.source_system = base.source_system
   and q.survey_id = base.survey_id
   and q.question = base.question
left join {{ ref('survey_choices') }} c
    on c.source_system = base.source_system
   and c.survey_id = base.survey_id
   and c.choice_list = q.choice_list
   and c.value = base.answer
{% else %}
select
    base.*,
    cast(null as {{ dbt.type_string() }}) as question_label,
    cast(null as {{ dbt.type_string() }}) as question_type,
    cast(null as {{ dbt.type_string() }}) as choice_list,
    cast(null as {{ dbt.type_int() }}) as question_order,
    cast(null as {{ dbt.type_string() }}) as answer_label,
    cast(null as {{ dbt.type_string() }}) as definition_version
from base
{% endif %}
