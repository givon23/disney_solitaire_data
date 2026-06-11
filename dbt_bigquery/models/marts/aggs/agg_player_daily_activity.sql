{{
    config(
        materialized         = 'incremental',
        partition_by         = {'field': 'event_date', 'data_type': 'date'},
        cluster_by           = ['player_id'],
        incremental_strategy = 'insert_overwrite'
    )
}}

with events as (

    select *
    from {{ ref('stg_game__events') }}

    {% if is_incremental() %}
        where event_date >= date_sub(current_date(), interval 3 day)
    {% endif %}

),

players as (

    select * from {{ ref('dim_players') }}

),

daily as (

    select
        e.event_date,
        e.player_id,
        p.install_date,

        date_diff(
            e.event_date, p.install_date, day
        )                                            as days_since_install,

        p.platform,
        p.country,
        p.media_source,
        p.acquisition_type,

        count(distinct e.session_id)                 as sessions,
        countif(e.event_name = 'level_complete')     as levels_completed,
        countif(e.event_name = 'level_fail')         as levels_failed,
        countif(e.event_name = 'booster_use')        as boosters_used,
        sum(e.coins_earned)                          as coins_earned,
        sum(e.coins_spent)                           as coins_spent,
        true                                         as is_active

    from events e
    inner join players p using (player_id)
    group by 1, 2, 3, 4, 5, 6, 7, 8

)

select * from daily
