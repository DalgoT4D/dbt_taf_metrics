{#
  Normalize a question name for joining melted submission keys to form
  definitions (the rtv-questionsdb rule): lowercase, strip leading/trailing
  punctuation. Must be applied identically to BOTH sides of the join, or the
  left join silently yields null metadata.
#}

{% macro normalize_question_key(col) %}
  {{ return(adapter.dispatch('normalize_question_key', 'dbt_taf_metrics')(col)) }}
{% endmacro %}

{% macro default__normalize_question_key(col) %}
  regexp_replace(lower({{ col }}), '^[^a-z0-9]+|[^a-z0-9_/]+$', '', 'g')
{% endmacro %}

{% macro bigquery__normalize_question_key(col) %}
  regexp_replace(lower({{ col }}), r'^[^a-z0-9]+|[^a-z0-9_/]+$', '')
{% endmacro %}
