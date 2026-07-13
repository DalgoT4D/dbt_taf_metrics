{#- Choice lists from the connector's `asset_contents` stream: one row per
    content.choices row per asset. Decodes coded answers into labels. -#}

{% set cfg = var('taf_metrics', {}).get('kobotoolbox', {}) %}
{{ config(enabled=('kobotoolbox' in var('taf_metrics', {}).get('sources', []) and cfg.get('definitions_table') is not none)) }}

{% set form_map = cfg.get('form_map', {}) %}
{% set row_col = adapter.quote('row') %}

select
    'kobotoolbox' as source_system,
    case
        {% for table_name, asset_uid in form_map.items() %}
        when asset_uid = '{{ asset_uid }}' then '{{ table_name }}'
        {% endfor %}
        else {{ airbyte_stream_name('asset_name') }}
    end as survey_id,
    version_id as survey_version,
    {{ json_get(row_col, 'list_name') }} as choice_list,
    coalesce(
        {{ json_get(row_col, 'name') }},
        {{ json_get(row_col, '$autovalue') }}
    ) as value,
    coalesce(
        {{ json_get_idx(row_col, 'label', 0) }},
        {{ json_get(row_col, 'label') }}
    ) as label
from {{ taf_relation('kobotoolbox', cfg.get('definitions_table')) }}
where sheet = 'choices'
  and {{ json_get(row_col, 'list_name') }} is not null
