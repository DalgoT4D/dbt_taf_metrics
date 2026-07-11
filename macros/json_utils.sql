{#
  Cross-warehouse JSON scalar extraction.
  json_get(col, 'a')           -> col->>'a'               / json_value(col.a)
  json_get(col, 'a', 'b')      -> col->'a'->>'b'          / json_value(col.a.b)
  json_get_idx(col, 'a', 0)    -> col->'a'->>0            / json_value(col.a[0])
#}

{% macro json_get(col, k1, k2=none, k3=none, k4=none) %}
  {{ return(adapter.dispatch('json_get', 'dbt_taf_metrics')(col, k1, k2, k3, k4)) }}
{% endmacro %}

{% macro default__json_get(col, k1, k2, k3, k4) %}
  {%- set path = [k1, k2, k3, k4] | reject('none') | list -%}
  ({{ col }}::jsonb {% for k in path %}{% if loop.last %}->>{% else %}->{% endif %} '{{ k }}'{% endfor %})
{% endmacro %}

{% macro bigquery__json_get(col, k1, k2, k3, k4) %}
  {%- set path = [k1, k2, k3, k4] | reject('none') | list -%}
  json_value({{ col }}, '$.{% for k in path %}"{{ k }}"{% if not loop.last %}.{% endif %}{% endfor %}')
{% endmacro %}

{% macro json_get_idx(col, key, idx) %}
  {{ return(adapter.dispatch('json_get_idx', 'dbt_taf_metrics')(col, key, idx)) }}
{% endmacro %}

{% macro default__json_get_idx(col, key, idx) %}
  ({{ col }}::jsonb -> '{{ key }}' ->> {{ idx }})
{% endmacro %}

{% macro bigquery__json_get_idx(col, key, idx) %}
  json_value({{ col }}, '$."{{ key }}"[{{ idx }}]')
{% endmacro %}
