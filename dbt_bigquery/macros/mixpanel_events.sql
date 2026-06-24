-- Returns the standard base columns shared by every Mixpanel event table.
-- Call inside a SELECT after a 'deduped' CTE. Add a trailing comma when
-- event-specific columns follow, e.g.:  {{ mixpanel_base_fields() }}, level_id
{% macro mixpanel_base_fields() %}
    insert_id                                           as event_id,
    distinct_id                                         as player_id,
    timestamp_seconds(cast(time as int64))              as event_timestamp,
    date(timestamp_seconds(cast(time as int64)))        as event_date,
    session_id,
    lower(nullif(trim(platform),     ''))               as platform,
    upper(nullif(trim(country),      ''))               as country,
    nullif(trim(app_version),        '')                as app_version,
    nullif(trim(device_model),       '')                as device_model,
    nullif(trim(ab_group),           '')                as ab_group
{% endmacro %}
