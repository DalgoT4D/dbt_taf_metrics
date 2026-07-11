{#- Spec: Day-N retention curve. Cohort = a user's first active day;
    retention = share of the cohort active again N days later. -#}

{% set cfg = var('taf_metrics', {}) %}
{% set enabled = 'glific' in cfg.get('sources', []) or 'turn' in cfg.get('sources', []) %}
{{ config(enabled=enabled) }}

with user_activity as (
    select distinct
        user_id,
        cast(created_at as date) as activity_date
    from {{ ref('messages') }}
    where sender_type = 'user'
      and user_id is not null
),

cohorts as (
    select
        user_id,
        min(activity_date) as cohort_date
    from user_activity
    group by 1
),

activity_with_lag as (
    select
        ua.user_id,
        c.cohort_date,
        ua.activity_date,
        {{ dbt.datediff('c.cohort_date', 'ua.activity_date', 'day') }} as day_number
    from user_activity ua
    join cohorts c
        on ua.user_id = c.user_id
),

cohort_sizes as (
    select
        cohort_date,
        count(distinct user_id) as cohort_size
    from cohorts
    group by 1
)

select
    a.cohort_date,
    a.day_number,
    count(*) as active_users,
    cs.cohort_size,
    count(*) * 1.0 / cs.cohort_size as retention
from activity_with_lag a
join cohort_sizes cs
    on a.cohort_date = cs.cohort_date
group by 1, 2, 4
