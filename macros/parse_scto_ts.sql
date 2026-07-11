{#
  SurveyCTO wide-JSON timestamps look like "Apr 2, 2024 3:34:15 PM".
  Override the format per org via taf_metrics.surveycto.timestamp_format
  (Postgres to_timestamp / BigQuery parse_timestamp syntax respectively is
  handled here; the var only switches known variants if needed later).
#}

{% macro parse_scto_ts(col) %}
  {{ return(adapter.dispatch('parse_scto_ts', 'dbt_taf_metrics')(col)) }}
{% endmacro %}

{% macro default__parse_scto_ts(col) %}
  to_timestamp({{ col }}, 'Mon DD, YYYY HH12:MI:SS AM')
{% endmacro %}

{% macro bigquery__parse_scto_ts(col) %}
  safe.parse_timestamp('%b %e, %Y %l:%M:%S %p', {{ col }})
{% endmacro %}
