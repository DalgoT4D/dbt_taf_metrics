{#
  Config helpers. All org-level configuration lives in the `taf_metrics` var
  set in the consuming project's dbt_project.yml.
#}

{% macro taf_config() %}
  {{ return(var('taf_metrics', {})) }}
{% endmacro %}

{% macro taf_source_cfg(source_name) %}
  {{ return(taf_config().get(source_name, {})) }}
{% endmacro %}

{#- Build a relation from the source's configured database/schema + a table name. -#}
{% macro taf_relation(source_name, table_name) %}
  {%- set cfg = taf_source_cfg(source_name) -%}
  {%- set rel = api.Relation.create(
        database=cfg.get('database', target.database),
        schema=cfg.get('schema'),
        identifier=table_name) -%}
  {{ return(rel) }}
{% endmacro %}

{#- Survey sources with form definitions configured AND implemented. A source
    joins question labels/choices only when its connector ships a definition
    stream (kobotoolbox: asset_contents, >= 0.4.0) and the org sets
    taf_metrics.<source>.definitions_table. surveycto/commcare join this list
    as their connector streams land. -#}
{% macro taf_definition_sources() %}
  {%- set implemented = ['kobotoolbox'] -%}
  {%- set out = [] -%}
  {%- for s in implemented -%}
    {%- if s in taf_config().get('sources', []) and taf_config().get(s, {}).get('definitions_table') is not none -%}
      {%- do out.append(s) -%}
    {%- endif -%}
  {%- endfor -%}
  {{ return(out) }}
{% endmacro %}

{#- Submission-metadata keys excluded from the survey melt, per source.
    Extendable via taf_metrics.<source>.extra_exclude_keys. -#}
{% macro taf_exclude_keys(source_name) %}
  {%- set base = {
    'kobotoolbox': [
      '_id', '_uuid', '_submission_time', '_submitted_by', '_status',
      '_validation_status', '_notes', '_tags', '_geolocation', '_attachments',
      '_xform_id_string', '__version__', 'formhub/uuid', 'meta/instanceid',
      'meta/rootuuid', 'meta/deprecatedid', 'start', 'end', 'starttime',
      'endtime', 'today', 'deviceid', 'username', 'phonenumber', 'simserial',
      'subscriberid', 'audit'
    ],
    'surveycto': [
      'completiondate', 'submissiondate', 'today', 'starttime', 'endtime',
      'duration', 'form_id', 'formdef_version', 'version', 'instanceid',
      'key', 'instancename', 'caseid', 'review_quality', 'review_status',
      'userid', 'deviceid', 'simid', 'devicephonenum', 'username',
      'device_info', 'text_audit', 'audio_audit'
    ],
    'commcare': [
      '@name', '@version', '@uiversion', '@xmlns', '#type', 'meta', 'case'
    ]
  } -%}
  {%- set extra = taf_source_cfg(source_name).get('extra_exclude_keys', []) -%}
  {{ return(base[source_name] + extra) }}
{% endmacro %}
