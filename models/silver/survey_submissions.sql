{#- One row per submission: the macro-transaction grain used by the survey
    metrics (active workers, volume, location completeness). -#}

{% set enabled_sources = var('taf_metrics', {}).get('sources', []) %}
{% set survey_sources = [] %}
{% for s in ['surveycto', 'kobotoolbox', 'commcare'] %}
  {% if s in enabled_sources %}{% do survey_sources.append(s) %}{% endif %}
{% endfor %}

{{ config(enabled=(survey_sources | length > 0)) }}

with subs as (
    {% for s in survey_sources %}
    select
        source_system,
        survey_id,
        survey_version,
        submission_id,
        worker_id,
        submitted_at,
        latitude,
        longitude,
        respondent_id
    from {{ ref('stg_' ~ s ~ '__submissions') }}
    {% if not loop.last %}union all{% endif %}
    {% endfor %}
),

answer_counts as (
    select
        source_system,
        submission_id,
        count(*) as n_answers
    from {{ ref('survey_answers') }}
    group by 1, 2
)

select
    s.source_system,
    s.survey_id,
    s.survey_version,
    s.submission_id,
    s.worker_id,
    s.submitted_at,
    s.latitude,
    s.longitude,
    s.latitude is not null and s.longitude is not null as has_location,
    s.respondent_id,
    coalesce(a.n_answers, 0) as n_answers
from subs s
left join answer_counts a
    on a.source_system = s.source_system
   and a.submission_id = s.submission_id
