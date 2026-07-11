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
)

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
