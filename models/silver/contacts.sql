{#- One row per chat user. Names and raw phone numbers are intentionally not
    selected (PII); properties are exposed long-format in contact_properties. -#}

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
        {{ hash_pii('phone') }} as user_id,
        language,
        status,
        optin_time as opted_in_at,
        optout_time as opted_out_at,
        last_message_at,
        inserted_at as first_seen_at
    from {{ ref('stg_glific__contacts') }}
),
{% endif %}
{% if 'turn' in chat_sources %}
turn as (
    select
        'turn' as source_system,
        {{ hash_pii('urn') }} as user_id,
        cast(null as string) as language,
        cast(null as string) as status,
        cast(null as timestamp) as opted_in_at,
        cast(null as timestamp) as opted_out_at,
        cast(null as timestamp) as last_message_at,
        inserted_at as first_seen_at
    from {{ ref('stg_turn__contacts') }}
),
{% endif %}

unioned as (
    {% for s in chat_sources %}
    select * from {{ s }}
    {% if not loop.last %}union all{% endif %}
    {% endfor %}
)

select * from unioned
