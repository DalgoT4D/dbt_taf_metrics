{#
  Extract a nested JSON *object* (not scalar) — used to select the CommCare
  `form` subtree as the melt target.
#}

{% macro json_get_obj(col, key) %}
  {{ return(adapter.dispatch('json_get_obj', 'dbt_taf_metrics')(col, key)) }}
{% endmacro %}

{% macro default__json_get_obj(col, key) %}
  ({{ col }}::jsonb -> '{{ key }}')
{% endmacro %}

{% macro bigquery__json_get_obj(col, key) %}
  json_query({{ col }}, '$."{{ key }}"')
{% endmacro %}
