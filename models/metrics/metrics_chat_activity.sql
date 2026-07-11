{#- Spec: DAU + rolling 7-day WAU + rolling 30-day MAU per day, cut by user
    property. Every metric also appears under property='_all'. -#}

{% set cfg = var('taf_metrics', {}) %}
{% set enabled = 'glific' in cfg.get('sources', []) or 'turn' in cfg.get('sources', []) %}
{{ config(enabled=enabled) }}

{% set start_date = cfg.get('start_date', '2022-01-01') %}

with user_days as (
    select distinct
        cast(created_at as date) as activity_date,
        user_id
    from {{ ref('messages') }}
    where sender_type = 'user'
      and user_id is not null
),

props as (
    select user_id, property, value
    from {{ ref('contact_properties') }}
    {% if cfg.get('user_properties') %}
    where property in ({% for p in cfg.get('user_properties') %}'{{ p | lower }}'{% if not loop.last %}, {% endif %}{% endfor %})
    {% endif %}

    union all

    select distinct user_id, '_all' as property, '_all' as value
    from user_days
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
    coalesce(p.property, '_all') as property,
    coalesce(p.value, '_all') as value,
    count(distinct case when ud.activity_date = cast(s.date_day as date)
                        then ud.user_id end) as dau,
    count(distinct case when ud.activity_date > {{ dbt.dateadd('day', -7, 'cast(s.date_day as date)') }}
                        then ud.user_id end) as wau_rolling,
    count(distinct ud.user_id) as mau_rolling
from spine s
left join user_days ud
    on ud.activity_date > {{ dbt.dateadd('day', -30, 'cast(s.date_day as date)') }}
   and ud.activity_date <= cast(s.date_day as date)
left join props p
    on p.user_id = ud.user_id
group by 1, 2, 3
