{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- set prefix = var('dataset_prefix', target.schema) -%}
    {%- if custom_schema_name is none or custom_schema_name | trim == '' -%}
        {{ prefix }}
    {%- else -%}
        {{ prefix }}_{{ custom_schema_name | trim }}
    {%- endif -%}
{%- endmacro %}
