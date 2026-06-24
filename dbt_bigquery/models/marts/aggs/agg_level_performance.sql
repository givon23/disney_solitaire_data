{{ config(materialized = 'table') }}

with attempts as (

    select
        level_id,
        world_id,
        player_id,
        outcome,
        stars_earned,
        moves_used,
        time_seconds
    from {{ ref('fct_level_attempts') }}
    where outcome in ('complete', 'fail')

),

booster_by_level as (

    select
        level_id,
        count(*)                                        as total_booster_events,
        count(distinct player_id)                       as players_used_booster
    from {{ ref('stg_game__events__booster_used') }}
    where level_id is not null
    group by 1

),

level_stats as (

    select
        level_id,
        world_id,
        count(*)                                        as total_attempts,
        count(distinct player_id)                       as unique_players,
        countif(outcome = 'complete')                   as total_wins,
        countif(outcome = 'fail')                       as total_fails,
        round(safe_divide(
            countif(outcome = 'complete'), count(*)), 4) as win_rate,
        round(avg(case when moves_used   is not null then moves_used   end), 1) as avg_moves_used,
        round(avg(case when time_seconds is not null then time_seconds end), 1) as avg_time_seconds,
        round(avg(case when outcome = 'complete' then stars_earned end), 2)     as avg_stars_earned

    from attempts
    group by 1, 2

),

-- Players who failed a level and never returned (proxy for level-induced churn)
dropout as (

    select
        level_id,
        count(distinct player_id)                       as players_who_dropped
    from (
        select
            player_id,
            level_id,
            countif(outcome = 'fail')    as fails,
            countif(outcome = 'complete') as wins
        from attempts
        group by 1, 2
    )
    where fails > 0 and wins = 0
    group by 1

),

levels as (
    select level_id, world_id, level_name, world_name, difficulty
    from {{ ref('dim_levels') }}
),

worlds as (
    select world_id, world_name, world_order, theme
    from {{ ref('dim_worlds') }}
),

final as (

    select
        ls.level_id,
        l.level_name,
        l.difficulty,
        ls.world_id,
        l.world_name,
        w.world_order,
        w.theme,
        ls.total_attempts,
        ls.unique_players,
        ls.total_wins,
        ls.total_fails,
        ls.win_rate,
        ls.avg_moves_used,
        ls.avg_time_seconds,
        ls.avg_stars_earned,
        coalesce(b.total_booster_events, 0)             as total_booster_events,
        coalesce(b.players_used_booster, 0)             as players_used_booster,
        round(safe_divide(
            coalesce(b.players_used_booster, 0), ls.unique_players
        ), 4)                                           as booster_usage_rate,
        coalesce(d.players_who_dropped,  0)             as players_who_dropped,
        round(safe_divide(
            coalesce(d.players_who_dropped, 0), ls.unique_players
        ), 4)                                           as dropout_rate

    from level_stats ls
    left join levels        l using (level_id)
    left join worlds        w using (world_id)
    left join booster_by_level b using (level_id)
    left join dropout       d using (level_id)

)

select * from final
