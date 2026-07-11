{{ config(enabled=('glific' in var('taf_metrics', {}).get('sources', []))) }}

{#- Glific BigQuery export `contacts`; latest row per phone. `fields` is a
    repeated struct (label, value, type) of custom contact properties. -#}

with src as (
    select * from {{ taf_relation('glific', 'contacts') }}
),

deduped as (
    select
        *,
        row_number() over (
            partition by phone
            order by updated_at desc
        ) as _rn
    from src
)

select
    cast(id as string) as contact_pk,
    phone,
    name,
    language,
    status,
    optin_time,
    optout_time,
    last_message_at,
    fields,
    group_labels,
    contact_type,
    inserted_at,
    updated_at
from deduped
where _rn = 1
