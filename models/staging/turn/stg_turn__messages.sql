{{ config(enabled=('turn' in var('taf_metrics', {}).get('sources', []))) }}

{#- Turn.io BigQuery export `messages`. Turn live-streams updates as NEW ROWS,
    so deduping by id is mandatory (per Turn's own data dictionary). -#}

with src as (
    select * from {{ taf_relation('turn', 'messages') }}
),

deduped as (
    select
        *,
        row_number() over (
            partition by id
            order by inserted_at desc
        ) as _rn
    from src
)

select
    cast(id as string) as message_id,
    direction,                        -- 'inbound' | 'outbound'
    from_addr,
    author_type,                      -- 'OWNER' (human operator) | 'SYSTEM' (automation)
    json_extract_scalar(author, '$.journey_uuid') as journey_uuid,
    json_extract_scalar(author, '$.name') as author_name,
    cast(chat_id as string) as conversation_id,
    content,
    message_type,
    has_media,
    last_status as delivery_status,
    in_reply_to,
    inserted_at as created_at
from deduped
where _rn = 1
