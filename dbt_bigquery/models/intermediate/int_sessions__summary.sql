-- Pairs session_start with session_end to produce one row per session with
-- duration and level outcome counts. Sessions without a matching session_end
-- (e.g. app crash) are kept with null duration.
with starts as (

    select
        session_id,
        player_id,
        event_date,
        event_timestamp                                 as session_start_at,
        platform,
        country
    from {{ ref('stg_game__events__session_start') }}

),

ends as (

    select
        session_id,
        player_id,
        event_timestamp                                 as session_end_at,
        session_length_seconds
    from {{ ref('stg_game__events__session_end') }}

),

level_outcomes as (

    select
        session_id,
        countif(outcome = 'complete')                   as levels_completed,
        countif(outcome = 'fail')                       as levels_failed
    from {{ ref('int_levels__attempts') }}
    group by 1

),

joined as (

    select
        s.session_id,
        s.player_id,
        s.event_date                                    as session_date,
        s.session_start_at,
        e.session_end_at,
        coalesce(
            e.session_length_seconds,
            timestamp_diff(e.session_end_at, s.session_start_at, second)
        )                                               as duration_seconds,
        coalesce(lo.levels_completed, 0)                as levels_completed,
        coalesce(lo.levels_failed,    0)                as levels_failed,
        s.platform,
        s.country
    from starts s
    left join ends          e  using (session_id, player_id)
    left join level_outcomes lo using (session_id)

)

select * from joined
