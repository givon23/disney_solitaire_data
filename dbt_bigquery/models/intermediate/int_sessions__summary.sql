with events as (

    select * from {{ ref('stg_game__events') }}

),

sessions as (

    select
        session_id,
        player_id,
        event_date,
        platform,
        country,

        min(event_timestamp)                         as session_start_at,
        max(event_timestamp)                         as session_end_at,
        timestamp_diff(
            max(event_timestamp),
            min(event_timestamp),
            second
        )                                            as duration_seconds,

        countif(event_name = 'level_complete')       as levels_completed,
        countif(event_name = 'level_fail')           as levels_failed,
        countif(event_name = 'booster_use')          as boosters_used,
        sum(coins_earned)                            as coins_earned,
        sum(coins_spent)                             as coins_spent

    from events
    group by 1, 2, 3, 4, 5

)

select * from sessions
