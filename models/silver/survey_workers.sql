{#- Worker (enumerator) dimension derived from submissions. Phase 2 enriches
    CommCare workers from a `users` connector stream (email, primary location,
    user_data.*) and supports a seed CSV for SurveyCTO/Kobo worker attributes. -#}

{% set enabled_sources = var('taf_metrics', {}).get('sources', []) %}
{% set survey_sources = [] %}
{% for s in ['surveycto', 'kobotoolbox', 'commcare'] %}
  {% if s in enabled_sources %}{% do survey_sources.append(s) %}{% endif %}
{% endfor %}

{{ config(enabled=(survey_sources | length > 0)) }}

select
    source_system,
    worker_id,
    min(submitted_at) as first_submission_at,
    max(submitted_at) as last_submission_at,
    count(distinct submission_id) as n_submissions,
    count(distinct survey_id) as n_surveys
from {{ ref('survey_submissions') }}
where worker_id is not null
group by 1, 2
