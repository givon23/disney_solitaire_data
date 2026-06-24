-- Pairs level_start with its outcome (level_complete or level_fail) into one
-- attempt record. outcome is derived from which table provided the end event.
with starts as (

    select
        event_id                                        as start_event_id,
        player_id,
        session_id,
        event_date,
        event_timestamp                                 as started_at,
        level_id,
        platform,
        country
    from {{ ref('stg_game__events__level_start') }}

),

completes as (

    select
        event_id                                        as end_event_id,
        player_id,
        session_id,
        level_id,
        event_timestamp                                 as ended_at,
        stars_earned,
        moves_used,
        time_seconds,
        'complete'                                      as outcome
    from {{ ref('stg_game__events__level_complete') }}

),

fails as (

    select
        event_id                                        as end_event_id,
        player_id,
        session_id,
        level_id,
        event_timestamp                                 as ended_at,
        cast(null as int64)                             as stars_earned,
        moves_used,
        time_seconds,
        'fail'                                          as outcome
    from {{ ref('stg_game__events__level_fail') }}

),

outcomes as (
    select * from completes
    union all
    select * from fails
),

-- Left join: keep all starts, even if no matching outcome arrived yet
-- (player still in-level at time of extract, or event delayed)
joined as (

    select
        s.start_event_id                                as event_id,
        s.player_id,
        s.session_id,
        s.event_date,
        s.started_at,
        o.ended_at,
        s.level_id,
        s.platform,
        s.country,
        coalesce(o.outcome, 'in_progress')              as outcome,
        o.stars_earned,
        o.moves_used,
        o.time_seconds,
        o.end_event_id
    from starts s
    left join outcomes o
        on  s.player_id  = o.player_id
        and s.session_id = o.session_id
        and s.level_id   = o.level_id

)

select * from joined
