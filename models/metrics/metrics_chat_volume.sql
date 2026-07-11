{#- Message volume by day and sender_type (user / assistant / system):
    supporting tiles for the Chat Engagement dashboard. -#}

{% set cfg = var('taf_metrics', {}) %}
{% set enabled = 'glific' in cfg.get('sources', []) or 'turn' in cfg.get('sources', []) %}
{{ config(enabled=enabled) }}

select
    cast(created_at as date) as date,
    source_system,
    sender_type,
    count(*) as n_messages,
    count(distinct user_id) as n_users,
    count(distinct case when has_media then message_id end) as n_media_messages
from {{ ref('messages') }}
group by 1, 2, 3
