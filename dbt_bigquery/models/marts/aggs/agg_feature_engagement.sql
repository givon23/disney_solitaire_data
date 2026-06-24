{{
    config(
        materialized         = 'incremental',
        partition_by         = {'field': 'event_date', 'data_type': 'date'},
        cluster_by           = ['feature', 'platform'],
        incremental_strategy = 'insert_overwrite'
    )
}}

-- One row per event_date × feature × platform × country.
-- Measures daily feature penetration (% of DAU who engaged with each feature).
with dau_base as (

    select
        event_date,
        player_id,
        platform,
        country,
        acquisition_type,
        puzzles_attempted,
        puzzles_completed,
        album_cards_collected,
        albums_completed,
        pet_feeds,
        pet_levelups
    from {{ ref('agg_player_daily_activity') }}

    {% if is_incremental() %}
        where event_date >= date_sub(current_date(), interval 3 day)
    {% endif %}

),

puzzle as (

    select
        event_date,
        'puzzle'                                        as feature,
        platform,
        country,
        acquisition_type,
        count(distinct player_id)                       as dau_total,
        count(distinct case when puzzles_attempted > 0 then player_id end) as dau_used_feature,
        sum(puzzles_attempted)                          as total_attempts,
        sum(puzzles_completed)                          as total_completions,
        round(safe_divide(
            sum(puzzles_completed), nullif(sum(puzzles_attempted), 0)
        ), 4)                                           as completion_rate
    from dau_base
    group by 1, 2, 3, 4, 5

),

album as (

    select
        event_date,
        'album'                                         as feature,
        platform,
        country,
        acquisition_type,
        count(distinct player_id)                       as dau_total,
        count(distinct case when album_cards_collected > 0 then player_id end) as dau_used_feature,
        sum(album_cards_collected)                      as total_attempts,
        sum(albums_completed)                           as total_completions,
        round(safe_divide(
            sum(albums_completed), nullif(count(distinct player_id), 0)
        ), 4)                                           as completion_rate
    from dau_base
    group by 1, 2, 3, 4, 5

),

pet as (

    select
        event_date,
        'pet'                                           as feature,
        platform,
        country,
        acquisition_type,
        count(distinct player_id)                       as dau_total,
        count(distinct case when pet_feeds > 0 then player_id end) as dau_used_feature,
        sum(pet_feeds)                                  as total_attempts,
        sum(pet_levelups)                               as total_completions,
        round(safe_divide(
            sum(pet_levelups), nullif(sum(pet_feeds), 0)
        ), 4)                                           as completion_rate
    from dau_base
    group by 1, 2, 3, 4, 5

),

unioned as (
    select * from puzzle
    union all
    select * from album
    union all
    select * from pet
)

select
    *,
    round(safe_divide(dau_used_feature, nullif(dau_total, 0)), 4) as feature_penetration_rate
from unioned
