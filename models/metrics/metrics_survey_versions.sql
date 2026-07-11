{#- Spec: survey version distribution — submissions per (survey, version) per
    day, to monitor compliance with the latest deployed forms. -#}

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
    survey_version,
    count(distinct submission_id) as n_submissions,
    count(distinct worker_id) as n_workers
from {{ ref('survey_submissions') }}
where submitted_at is not null
group by 1, 2, 3, 4
