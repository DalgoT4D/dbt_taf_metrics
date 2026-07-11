{#
  Join-preserving pseudonymization of phone-number identifiers.

  normalize_phone(): strip `whatsapp:` URN prefix, all non-digits, and a
  leading international `00`. Normalization is applied identically everywhere
  an identifier appears, so the hashed ids join across messages/contacts/
  contact_properties and across Glific <-> Turn for the same person.

  hash_pii(): keyed hash of the normalized value with the org-level salt
  (var taf_metrics.pii_salt - set it from an env var in production). When
  taf_metrics.mask_pii is false, returns the normalized value un-hashed.

  Postgres uses md5 (built-in); BigQuery uses sha256. The hash only needs to
  pseudonymize consistently within one warehouse, so the algorithms differing
  across engines is acceptable.
#}

{% macro normalize_phone(col) %}
  {{ return(adapter.dispatch('normalize_phone', 'dbt_taf_metrics')(col)) }}
{% endmacro %}

{% macro default__normalize_phone(col) %}
  regexp_replace(regexp_replace(regexp_replace({{ col }}, '^whatsapp:', ''), '[^0-9]', '', 'g'), '^00', '')
{% endmacro %}

{% macro bigquery__normalize_phone(col) %}
  regexp_replace(regexp_replace(regexp_replace({{ col }}, r'^whatsapp:', ''), r'[^0-9]', ''), r'^00', '')
{% endmacro %}

{% macro hash_pii(col) %}
  {%- set salt = taf_config().get('pii_salt', 'taf-metrics') -%}
  {%- if taf_config().get('mask_pii', true) -%}
    {{ adapter.dispatch('hash_expr', 'dbt_taf_metrics')(salt, normalize_phone(col)) }}
  {%- else -%}
    {{ normalize_phone(col) }}
  {%- endif -%}
{% endmacro %}

{% macro default__hash_expr(salt, expr) %}
  md5('{{ salt }}' || {{ expr }})
{% endmacro %}

{% macro bigquery__hash_expr(salt, expr) %}
  to_hex(sha256(concat('{{ salt }}', {{ expr }})))
{% endmacro %}
