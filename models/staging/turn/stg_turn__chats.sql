{{ config(enabled=('turn' in var('taf_metrics', {}).get('sources', []))) }}

{#- Turn.io `chats`: maps chat_id -> contact phone (`owner`). Deduped latest. -#}

with src as (
    select * from {{ taf_relation('turn', 'chats') }}
),

deduped as (
    select
        *,
        row_number() over (
            partition by id
            order by updated_at desc
        ) as _rn
    from src
)

select
    cast(id as string) as conversation_id,
    owner,                            -- contact phone number
    cast(contact_id as string) as contact_pk,
    state,
    inbound_timestamp,
    outbound_timestamp
from deduped
where _rn = 1
