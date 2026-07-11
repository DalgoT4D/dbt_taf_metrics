{#- Spec: Daily Active Workers (DAW), rolling 7-day WAW, rolling 30-day MAW,
    daily submission volume, and average submissions per active worker. -#}

{% set cfg = var('taf_metrics', {}) %}
{% set survey_enabled = [] %}
{% for s in ['surveycto', 'kobotoolbox', 'commcare'] %}
  {% if s in cfg.get('sources', []) %}{% do survey_enabled.append(s) %}{% endif %}
{% endfor %}
{{ config(enabled=(survey_enabled | length > 0)) }}

{% set start_date = cfg.get('start_date', '2022-01-01') %}

with subs as (
    select
        cast(submitted_at as date) as activity_date,
        worker_id,
        submission_id
    from {{ ref('survey_submissions') }}
    where submitted_at is not null
),

spine as (
    {{ dbt_utils.date_spine(
        datepart="day",
        start_date="cast('" ~ start_date ~ "' as date)",
        end_date=dbt.dateadd('day', 1, dbt.current_timestamp())
    ) }}
)

select
    cast(s.date_day as date) as date,
    count(distinct case when sub.activity_date = cast(s.date_day as date)
                        then sub.worker_id end) as daw,
    count(distinct case when sub.activity_date > {{ dbt.dateadd('day', -7, 'cast(s.date_day as date)') }}
                        then sub.worker_id end) as waw_rolling,
    count(distinct sub.worker_id) as maw_rolling,
    count(distinct case when sub.activity_date = cast(s.date_day as date)
                        then sub.submission_id end) as n_submissions,
    count(distinct case when sub.activity_date = cast(s.date_day as date)
                        then sub.submission_id end) * 1.0
        / nullif(count(distinct case when sub.activity_date = cast(s.date_day as date)
                                     then sub.worker_id end), 0) as avg_submissions_per_worker
from spine s
left join subs sub
    on sub.activity_date > {{ dbt.dateadd('day', -30, 'cast(s.date_day as date)') }}
   and sub.activity_date <= cast(s.date_day as date)
group by 1
