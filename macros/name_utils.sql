{#
  airbyte_stream_name: replicate how a Kobo form's display name becomes its
  warehouse table name, so definition rows (keyed by asset_uid + asset_name)
  can join to submissions (keyed by table name). The connector strips
  characters outside [a-zA-Z0-9 ] from the display name; Airbyte then
  normalizes to lower_snake. Orgs can bypass this heuristic entirely with
  taf_metrics.kobotoolbox.form_map ({table_name: asset_uid}).
#}

{% macro airbyte_stream_name(col) %}
  {{ return(adapter.dispatch('airbyte_stream_name', 'dbt_taf_metrics')(col)) }}
{% endmacro %}

{% macro default__airbyte_stream_name(col) %}
  replace(lower(regexp_replace({{ col }}, '[^a-zA-Z0-9 ]', '', 'g')), ' ', '_')
{% endmacro %}

{% macro bigquery__airbyte_stream_name(col) %}
  replace(lower(regexp_replace({{ col }}, r'[^a-zA-Z0-9 ]', '')), ' ', '_')
{% endmacro %}

{#
  split_token: 1-based token extraction, null when missing.
  Used to parse XLSForm 'type' ("select_one yesno" -> data_type, list_name).
#}

{% macro split_token(col, delim, idx) %}
  {{ return(adapter.dispatch('split_token', 'dbt_taf_metrics')(col, delim, idx)) }}
{% endmacro %}

{% macro default__split_token(col, delim, idx) %}
  nullif(split_part({{ col }}, '{{ delim }}', {{ idx }}), '')
{% endmacro %}

{% macro bigquery__split_token(col, delim, idx) %}
  split({{ col }}, '{{ delim }}')[safe_offset({{ idx - 1 }})]
{% endmacro %}
