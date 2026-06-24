{{ config(
    materialized='incremental',
    partition_by={'field': 'event_date', 'data_type': 'date'},
    cluster_by=['player_id', 'spend_segment'],
    incremental_strategy='insert_overwrite'
) }}

with events as (
    select * from {{ ref('stg_game__events__album_card_collected') }}
    {% if is_incremental() %}
    where event_date >= date_sub(current_date(), interval 3 day)
    {% endif %}
),

players  as (select * from {{ ref('dim_players') }}),
segments as (select * from {{ ref('agg_player_segments') }})

select
    e.*,
    {{ analytics_player_context() }}

from events   e
{{ analytics_player_context_joins() }}
