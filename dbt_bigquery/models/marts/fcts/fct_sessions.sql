{{
    config(
        materialized         = 'incremental',
        partition_by         = {'field': 'session_date', 'data_type': 'date'},
        cluster_by           = ['player_id', 'platform'],
        incremental_strategy = 'insert_overwrite'
    )
}}

with sessions as (

    select *
    from {{ ref('int_sessions__summary') }}

    {% if is_incremental() %}
        where session_date >= date_sub(current_date(), interval 3 day)
    {% endif %}

),

players as (

    select
        player_id,
        install_date,
        media_source,
        acquisition_type
    from {{ ref('dim_players') }}

)

select
    s.session_id,
    s.player_id,
    s.session_date,
    s.session_start_at,
    s.session_end_at,
    s.duration_seconds,
    s.levels_completed,
    s.levels_failed,
    s.levels_completed + s.levels_failed                as levels_played,
    s.platform,
    s.country,
    p.install_date,
    p.media_source,
    p.acquisition_type

from sessions s
left join players p using (player_id)
