{{ config(materialized='table') }}

with players as (
    select * from {{ ref('dim_players') }}
),

activity as (
    select
        player_id,
        count(distinct event_date)              as days_active_total,
        max(event_date)                         as last_active_date,
        sum(sessions)                           as lifetime_sessions,
        sum(levels_completed)                   as lifetime_levels_completed,
        sum(levels_failed)                      as lifetime_levels_failed,
        sum(boosters_used)                      as lifetime_boosters_used,
        sum(coins_earned)                       as lifetime_coins_earned,
        sum(coins_spent)                        as lifetime_coins_spent,
        sum(puzzles_attempted)                  as lifetime_puzzles_attempted,
        sum(puzzles_completed)                  as lifetime_puzzles_completed,
        sum(album_cards_collected)              as lifetime_album_cards_collected,
        sum(albums_completed)                   as lifetime_albums_completed,
        sum(pet_feeds)                          as lifetime_pet_feeds,
        sum(pet_levelups)                       as lifetime_pet_levelups,
        sum(rewarded_ads_watched)               as lifetime_rewarded_ads_watched
    from {{ ref('agg_player_daily_activity') }}
    group by 1
),

segments as (
    select
        player_id,
        spend_segment,
        engagement_segment,
        total_revenue_usd,
        purchase_count,
        last_purchase_date,
        days_since_active
    from {{ ref('agg_player_segments') }}
),

first_purchase as (
    select
        player_id,
        min(purchase_date)                      as first_purchase_date
    from {{ ref('fct_revenue') }}
    where player_id is not null
    group by 1
),

cohorts as (
    select
        cohort_date,
        arpu_d7,
        arpu_d14,
        arpu_d30,
        conversion_rate_d30
    from {{ ref('agg_ltv_cohorts') }}
)

select
    -- Identity & acquisition
    p.player_id,
    p.install_date,
    p.platform,
    p.country,
    p.media_source,
    p.campaign,
    p.adset,
    p.acquisition_type,
    p.first_active_date,

    -- Activity lifetime totals
    a.last_active_date,
    s.days_since_active,
    a.days_active_total,
    a.lifetime_sessions,
    a.lifetime_levels_completed,
    a.lifetime_levels_failed,
    a.lifetime_boosters_used,
    a.lifetime_coins_earned,
    a.lifetime_coins_spent,
    a.lifetime_puzzles_attempted,
    a.lifetime_puzzles_completed,
    a.lifetime_album_cards_collected,
    a.lifetime_albums_completed,
    a.lifetime_pet_feeds,
    a.lifetime_pet_levelups,
    a.lifetime_rewarded_ads_watched,

    -- Monetization & segments
    s.spend_segment,
    s.engagement_segment,
    s.total_revenue_usd,
    s.purchase_count,
    s.last_purchase_date,
    s.spend_segment != 'free'                   as is_payer,
    fp.first_purchase_date,
    date_diff(fp.first_purchase_date, p.install_date, day) as days_to_first_purchase,

    -- Cohort benchmarks (how this player's install-date cohort performs on average)
    c.arpu_d7                                   as cohort_arpu_d7,
    c.arpu_d14                                  as cohort_arpu_d14,
    c.arpu_d30                                  as cohort_arpu_d30,
    c.conversion_rate_d30                       as cohort_conversion_rate_d30

from players            p
left join activity       a  using (player_id)
left join segments       s  using (player_id)
left join first_purchase fp using (player_id)
left join cohorts        c  on p.install_date = c.cohort_date
