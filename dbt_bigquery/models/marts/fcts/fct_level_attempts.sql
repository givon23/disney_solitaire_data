{{
    config(
        materialized         = 'incremental',
        partition_by         = {'field': 'event_date', 'data_type': 'date'},
        cluster_by           = ['player_id', 'level_id'],
        incremental_strategy = 'insert_overwrite'
    )
}}

with events as (

    select *
    from {{ ref('stg_game__events') }}
    where event_name in ('level_start', 'level_complete', 'level_fail')

    {% if is_incremental() %}
        and event_date >= date_sub(current_date(), interval 3 day)
    {% endif %}

),

levels as (

    select * from {{ ref('dim_levels') }}

),

final as (

    select
        e.event_id,
        e.player_id,
        e.session_id,
        e.event_date,
        e.event_timestamp,
        e.level_id,
        l.level_name,
        l.world_name,
        l.difficulty,
        e.event_name                                 as attempt_outcome,
        e.event_name = 'level_complete'              as is_win,
        e.event_name = 'level_fail'                  as is_fail,
        e.coins_earned,
        e.coins_spent,
        e.platform,
        e.country

    from events e
    left join levels l on e.level_id = l.level_id

)

select * from final
