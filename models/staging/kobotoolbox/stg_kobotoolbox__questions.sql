{#- Question definitions from the connector's `asset_contents` stream
    (source-kobotoolbox >= 0.4.0): one row per content.survey row per asset.
    Enabled only when taf_metrics.kobotoolbox.definitions_table is set.

    survey_id resolution: submissions are keyed by warehouse table name while
    definitions are keyed by asset_uid — resolved via the form_map var
    ({table_name: asset_uid}) with a heuristic fallback that replicates the
    connector's stream naming from asset_name. -#}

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
    asset_uid,
    version_id as survey_version,
    cast(row_index as {{ dbt.type_int() }}) as question_order,
    coalesce(
        {{ json_get(row_col, '$xpath') }},
        {{ json_get(row_col, 'name') }},
        {{ json_get(row_col, '$autoname') }}
    ) as question_path,
    coalesce(
        {{ json_get(row_col, 'name') }},
        {{ json_get(row_col, '$autoname') }}
    ) as question_name,
    coalesce(
        {{ json_get_idx(row_col, 'label', 0) }},
        {{ json_get(row_col, 'label') }}
    ) as question_label,
    {{ split_token(json_get(row_col, 'type'), ' ', 1) }} as question_type,
    coalesce(
        {{ json_get(row_col, 'select_from_list_name') }},
        {{ split_token(json_get(row_col, 'type'), ' ', 2) }}
    ) as choice_list,
    {{ json_get(row_col, 'required') }} as required,
    {{ json_get(row_col, 'relevant') }} as relevance,
    {{ json_get(row_col, 'calculation') }} as calculation,
    coalesce(
        {{ json_get_idx(row_col, 'hint', 0) }},
        {{ json_get(row_col, 'hint') }}
    ) as hint
from {{ taf_relation('kobotoolbox', cfg.get('definitions_table')) }}
where sheet = 'survey'
  and coalesce(
        {{ json_get(row_col, 'name') }},
        {{ json_get(row_col, '$autoname') }}
      ) is not null
