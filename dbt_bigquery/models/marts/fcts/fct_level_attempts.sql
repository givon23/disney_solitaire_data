{{
    config(
        materialized         = 'incremental',
        partition_by         = {'field': 'event_date', 'data_type': 'date'},
        cluster_by           = ['player_id', 'level_id'],
        incremental_strategy = 'insert_overwrite'
    )
}}

with attempts as (

    select *
    from {{ ref('int_levels__attempts') }}

    {% if is_incremental() %}
        where event_date >= date_sub(current_date(), interval 3 day)
    {% endif %}

),

levels as (

    select
        level_id,
        world_id,
        level_name,
        world_name,
        difficulty
    from {{ ref('dim_levels') }}

),

players as (

    select
        player_id,
        install_date,
        media_source,
        acquisition_type
    from {{ ref('dim_players') }}

),

final as (

    select
        a.event_id,
        a.player_id,
        a.session_id,
        a.event_date,
        a.started_at                                    as event_timestamp,
        a.level_id,
        l.world_id,
        l.level_name,
        l.world_name,
        l.difficulty,
        a.outcome,
        a.outcome = 'complete'                          as is_win,
        a.outcome = 'fail'                              as is_fail,
        a.stars_earned,
        a.moves_used,
        a.time_seconds,
        a.platform,
        a.country,
        p.install_date,
        p.media_source,
        p.acquisition_type

    from attempts a
    left join levels  l using (level_id)
    left join players p using (player_id)

)

select * from final
