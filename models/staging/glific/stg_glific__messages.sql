{{ config(enabled=('glific' in var('taf_metrics', {}).get('sources', []))) }}

{#- Glific BigQuery export `messages`. Continuous export can write updated
    rows; keep the latest version of each message id. BigQuery-only (chat
    transforms run in the export project). -#}

with src as (
    select * from {{ taf_relation('glific', 'messages') }}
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
    cast(id as string) as message_id,
    contact_phone,
    flow as direction,                -- 'inbound' | 'outbound'
    user_name as staff_name,          -- staff sender on manual outbound
    body,
    type as message_type,
    media_url is not null as has_media,
    bsp_status as delivery_status,
    is_hsm,
    cast(flow_id as string) as flow_id,
    flow_name,
    flow_uuid,
    flow_label,
    coalesce(inserted_at, sent_at) as created_at
from deduped
where _rn = 1
