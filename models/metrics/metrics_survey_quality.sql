{#- Spec: location data completeness — share of unique submissions with a
    recorded location, daily. Extensible with further quality checks
    (duration outliers, missing-answer rate) as they standardize. -#}

{% set cfg = var('taf_metrics', {}) %}
{% set survey_enabled = [] %}
{% for s in ['surveycto', 'kobotoolbox', 'commcare'] %}
  {% if s in cfg.get('sources', []) %}{% do survey_enabled.append(s) %}{% endif %}
{% endfor %}
{{ config(enabled=(survey_enabled | length > 0)) }}

select
    cast(submitted_at as date) as date,
    source_system,
    survey_id,
    count(distinct submission_id) as n_submissions,
    count(distinct case when has_location then submission_id end) as n_with_location,
    count(distinct case when has_location then submission_id end) * 1.0
        / nullif(count(distinct submission_id), 0) as location_completeness,
    avg(n_answers * 1.0) as avg_answers_per_submission
from {{ ref('survey_submissions') }}
where submitted_at is not null
group by 1, 2, 3
