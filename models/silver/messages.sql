{#- One row per chat message (the chat micro-transaction), unified across
    Glific and Turn.io per the standardized-metrics spec `messages` schema.
    user_id is the join-preserving hash of the contact's normalized phone. -#}

{% set enabled_sources = var('taf_metrics', {}).get('sources', []) %}
{% set chat_sources = [] %}
{% for s in ['glific', 'turn'] %}
  {% if s in enabled_sources %}{% do chat_sources.append(s) %}{% endif %}
{% endfor %}

{{ config(enabled=(chat_sources | length > 0)) }}

with
{% if 'glific' in chat_sources %}
glific as (
    select
        'glific' as source_system,
        message_id,
        {{ hash_pii('contact_phone') }} as user_id,
        created_at,
        case
            when direction = 'inbound' then 'user'
            when staff_name is not null then 'system'    -- human staff outbound
            else 'assistant'                             -- automated flow/broadcast
        end as sender_type,
        staff_name as sender_detail,
        cast(null as string) as conversation_id,
        message_type,
        has_media,
        delivery_status,
        flow_id,
        flow_name,
        flow_uuid
    from {{ ref('stg_glific__messages') }}
),
{% endif %}
{% if 'turn' in chat_sources %}
turn as (
    select
        'turn' as source_system,
        m.message_id,
        {{ hash_pii("coalesce(c.owner, case when m.direction = 'inbound' then m.from_addr end)") }} as user_id,
        m.created_at,
        case
            when m.direction = 'inbound' then 'user'
            when m.author_type = 'OWNER' then 'system'   -- human operator outbound
            else 'assistant'                             -- automation / journeys
        end as sender_type,
        m.author_name as sender_detail,
        m.conversation_id,
        m.message_type,
        m.has_media,
        m.delivery_status,
        m.journey_uuid as flow_id,
        cast(null as string) as flow_name,
        m.journey_uuid as flow_uuid
    from {{ ref('stg_turn__messages') }} m
    left join {{ ref('stg_turn__chats') }} c
        on c.conversation_id = m.conversation_id
),
{% endif %}

unioned as (
    {% for s in chat_sources %}
    select * from {{ s }}
    {% if not loop.last %}union all{% endif %}
    {% endfor %}
)

select * from unioned
