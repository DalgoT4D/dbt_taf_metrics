{#- Long-format user properties: (user_id, property, value). Powers the spec
    requirement of cutting every chat metric by any user property without
    hardcoding NGO-specific fields.
      - Glific: unnests the `fields` repeated struct (+ language, group labels)
      - Turn: extracts configured properties from the contact `details` JSON
        (Turn properties must be listed in taf_metrics.user_properties) -#}

{% set cfg = var('taf_metrics', {}) %}
{% set enabled_sources = cfg.get('sources', []) %}
{% set chat_sources = [] %}
{% for s in ['glific', 'turn'] %}
  {% if s in enabled_sources %}{% do chat_sources.append(s) %}{% endif %}
{% endfor %}
{% set user_properties = cfg.get('user_properties', []) %}

{{ config(enabled=(chat_sources | length > 0)) }}

with
{% if 'glific' in chat_sources %}
glific_fields as (
    select
        'glific' as source_system,
        {{ hash_pii('c.phone') }} as user_id,
        lower(f.label) as property,
        f.value as value
    from {{ ref('stg_glific__contacts') }} c,
        unnest(c.fields) as f
    where f.value is not null
    {% if user_properties %}
      and lower(f.label) in ({% for p in user_properties %}'{{ p | lower }}'{% if not loop.last %}, {% endif %}{% endfor %})
    {% endif %}
),

glific_builtins as (
    select
        'glific' as source_system,
        {{ hash_pii('phone') }} as user_id,
        'language' as property,
        language as value
    from {{ ref('stg_glific__contacts') }}
    where language is not null

    union all

    select
        'glific' as source_system,
        {{ hash_pii('phone') }} as user_id,
        'groups' as property,
        group_labels as value
    from {{ ref('stg_glific__contacts') }}
    where group_labels is not null
),
{% endif %}
{% if 'turn' in chat_sources and user_properties %}
turn_props as (
    {% for p in user_properties %}
    select
        'turn' as source_system,
        {{ hash_pii('urn') }} as user_id,
        '{{ p | lower }}' as property,
        json_extract_scalar(details, '$.{{ p }}') as value
    from {{ ref('stg_turn__contacts') }}
    where json_extract_scalar(details, '$.{{ p }}') is not null
    {% if not loop.last %}union all{% endif %}
    {% endfor %}
),
{% endif %}

unioned as (
    {% set blocks = [] %}
    {% if 'glific' in chat_sources %}{% do blocks.append('glific_fields') %}{% do blocks.append('glific_builtins') %}{% endif %}
    {% if 'turn' in chat_sources and user_properties %}{% do blocks.append('turn_props') %}{% endif %}
    {% for b in blocks %}
    select * from {{ b }}
    {% if not loop.last %}union all{% endif %}
    {% endfor %}
)

select distinct * from unioned
