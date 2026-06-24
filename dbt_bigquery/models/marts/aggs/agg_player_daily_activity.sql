{{
    config(
        materialized         = 'incremental',
        partition_by         = {'field': 'event_date', 'data_type': 'date'},
        cluster_by           = ['player_id'],
        incremental_strategy = 'insert_overwrite'
    )
}}

{% set date_filter %}
    {% if is_incremental() %}
        where event_date >= date_sub(current_date(), interval 3 day)
    {% endif %}
{% endset %}

with sessions as (

    select player_id, session_date as event_date, count(*) as sessions
    from {{ ref('int_sessions__summary') }}
    {{ date_filter }}
    group by 1, 2

),

level_activity as (

    select
        player_id,
        event_date,
        countif(outcome = 'complete')                   as levels_completed,
        countif(outcome = 'fail')                       as levels_failed
    from {{ ref('int_levels__attempts') }}
    {{ date_filter }}
    group by 1, 2

),

boosters as (

    select player_id, event_date, sum(count) as boosters_used
    from {{ ref('stg_game__events__booster_used') }}
    {{ date_filter }}
    group by 1, 2

),

coins_spent as (

    select player_id, event_date, sum(amount) as coins_spent
    from {{ ref('stg_game__events__currency_spent') }}
    where currency_type = 'coin'
    {{ date_filter }}
    group by 1, 2

),

coins_earned as (

    select player_id, event_date, sum(amount) as coins_earned
    from {{ ref('stg_game__events__currency_earned') }}
    where currency_type = 'coin'
    {{ date_filter }}
    group by 1, 2

),

puzzle_activity as (

    select
        player_id,
        event_date,
        count(*)                                        as puzzles_attempted,
        countif(outcome = 'win')                        as puzzles_completed
    from {{ ref('stg_game__events__puzzle_end') }}
    {{ date_filter }}
    group by 1, 2

),

album_activity as (

    select
        player_id,
        event_date,
        count(*)                                        as album_cards_collected
    from {{ ref('stg_game__events__album_card_collected') }}
    {{ date_filter }}
    group by 1, 2

),

album_completions as (

    select player_id, event_date, count(*) as albums_completed
    from {{ ref('stg_game__events__album_completed') }}
    {{ date_filter }}
    group by 1, 2

),

pet_activity as (

    select
        player_id,
        event_date,
        count(*)                                        as pet_feeds
    from {{ ref('stg_game__events__pet_fed') }}
    {{ date_filter }}
    group by 1, 2

),

pet_levelups as (

    select player_id, event_date, count(*) as pet_levelups
    from {{ ref('stg_game__events__pet_leveled_up') }}
    {{ date_filter }}
    group by 1, 2

),

ads as (

    select player_id, event_date, count(*) as rewarded_ads_watched
    from {{ ref('stg_game__events__ad_watched') }}
    {{ date_filter }}
    group by 1, 2

),

-- Union all player-dates across all event types to get the full active set
all_active as (
    select player_id, event_date from sessions
    union distinct
    select player_id, event_date from level_activity
    union distinct
    select player_id, event_date from boosters
),

players as (

    select
        player_id,
        install_date,
        platform,
        country,
        media_source,
        acquisition_type
    from {{ ref('dim_players') }}

),

final as (

    select
        a.event_date,
        a.player_id,
        p.install_date,
        date_diff(a.event_date, p.install_date, day)   as days_since_install,
        p.platform,
        p.country,
        p.media_source,
        p.acquisition_type,

        coalesce(s.sessions,              0)            as sessions,
        coalesce(la.levels_completed,     0)            as levels_completed,
        coalesce(la.levels_failed,        0)            as levels_failed,
        coalesce(b.boosters_used,         0)            as boosters_used,
        coalesce(ce.coins_earned,         0)            as coins_earned,
        coalesce(cs.coins_spent,          0)            as coins_spent,

        coalesce(pz.puzzles_attempted,    0)            as puzzles_attempted,
        coalesce(pz.puzzles_completed,    0)            as puzzles_completed,
        coalesce(alc.album_cards_collected, 0)          as album_cards_collected,
        coalesce(alx.albums_completed,    0)            as albums_completed,
        coalesce(pt.pet_feeds,            0)            as pet_feeds,
        coalesce(pl.pet_levelups,         0)            as pet_levelups,
        coalesce(ad.rewarded_ads_watched, 0)            as rewarded_ads_watched,

        true                                            as is_active

    from all_active a
    inner join players        p   using (player_id)
    left  join sessions       s   using (player_id, event_date)
    left  join level_activity la  using (player_id, event_date)
    left  join boosters       b   using (player_id, event_date)
    left  join coins_earned   ce  using (player_id, event_date)
    left  join coins_spent    cs  using (player_id, event_date)
    left  join puzzle_activity pz using (player_id, event_date)
    left  join album_activity  alc using (player_id, event_date)
    left  join album_completions alx using (player_id, event_date)
    left  join pet_activity    pt using (player_id, event_date)
    left  join pet_levelups    pl using (player_id, event_date)
    left  join ads             ad using (player_id, event_date)

)

select * from final
