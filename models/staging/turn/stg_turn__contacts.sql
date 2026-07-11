{{ config(enabled=('turn' in var('taf_metrics', {}).get('sources', []))) }}

{#- Turn.io `contacts`; latest row per contact. `details` is a JSON string of
    contact profile fields. -#}

with src as (
    select * from {{ taf_relation('turn', 'contacts') }}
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
    cast(id as string) as contact_pk,
    urn,                              -- phone in WhatsApp format
    details,
    is_deleted,
    inserted_at,
    updated_at
from deduped
where _rn = 1
  and coalesce(cast(is_deleted as string), 'false') != 'true'
