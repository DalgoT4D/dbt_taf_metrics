{#
  melt_json: unpivot a JSON document column into one row per (record, key).

  Emits a complete SELECT producing `id_cols` plus:
    question_key  - the JSON key (Kobo/SCTO keys are full group paths)
    answer        - the value as text (scalars) or JSON text (arrays/objects,
                    e.g. repeat groups - exploded downstream in Phase 2)

  Runtime key discovery on both warehouses: no per-form column lists, so form
  edits never break the model.
    - Postgres: jsonb_each_text lateral
    - BigQuery: JSON_KEYS + the JSON subscript operator (dynamic key access)

  `relation_sql` may be a relation or a CTE name; `exclude_keys` are compared
  case-insensitively.
#}

{% macro melt_json(relation_sql, id_cols, json_col, exclude_keys) %}
  {{ return(adapter.dispatch('melt_json', 'dbt_taf_metrics')(relation_sql, id_cols, json_col, exclude_keys)) }}
{% endmacro %}

{% macro default__melt_json(relation_sql, id_cols, json_col, exclude_keys) %}
    select
        {% for c in id_cols -%}
        src.{{ c }},
        {% endfor -%}
        kv.key as question_key,
        kv.value as answer
    from {{ relation_sql }} as src
    cross join lateral jsonb_each_text(src.{{ json_col }}::jsonb) as kv(key, value)
    where kv.value is not null
      and lower(kv.key) not in (
        {%- for k in exclude_keys %}'{{ k | lower }}'{% if not loop.last %}, {% endif %}{% endfor -%}
      )
{% endmacro %}

{% macro bigquery__melt_json(relation_sql, id_cols, json_col, exclude_keys) %}
    select
        {% for c in id_cols -%}
        src.{{ c }},
        {% endfor -%}
        k as question_key,
        coalesce(
            json_value(src.{{ json_col }}[k]),
            to_json_string(src.{{ json_col }}[k])
        ) as answer
    from {{ relation_sql }} as src,
        unnest(json_keys(src.{{ json_col }}, 1)) as k
    where json_type(src.{{ json_col }}[k]) != 'null'
      and lower(k) not in (
        {%- for k in exclude_keys %}'{{ k | lower }}'{% if not loop.last %}, {% endif %}{% endfor -%}
      )
{% endmacro %}
