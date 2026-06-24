{{ config(materialized = 'table') }}

-- Current snapshot of each player's engagement and spend segments.
-- Rebuilt fully on each run (no incremental — one row per player, not per date).
with activity as (

    select
        player_id,
        max(event_date)                                 as last_active_date,
        sum(sessions)                                   as lifetime_sessions,
        sum(levels_completed)                           as lifetime_levels_completed
    from {{ ref('agg_player_daily_activity') }}
    group by 1

),

revenue as (

    select
        player_id,
        sum(revenue_usd)                                as total_revenue_usd,
        count(*)                                        as purchase_count,
        max(purchase_date)                              as last_purchase_date
    from {{ ref('fct_revenue') }}
    where player_id is not null
    group by 1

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
        p.player_id,
        p.install_date,
        p.platform,
        p.country,
        p.media_source,
        p.acquisition_type,

        a.last_active_date,
        date_diff(current_date(), a.last_active_date, day) as days_since_active,
        a.lifetime_sessions,
        a.lifetime_levels_completed,

        -- Engagement segment based on recency
        case
            when date_diff(current_date(), p.install_date, day) <= 7
                then 'new'
            when date_diff(current_date(), a.last_active_date, day) <= 7
                then 'active'
            when date_diff(current_date(), a.last_active_date, day) <= 30
                then 'at_risk'
            else 'churned'
        end                                             as engagement_segment,

        coalesce(r.total_revenue_usd, 0)               as total_revenue_usd,
        coalesce(r.purchase_count,    0)               as purchase_count,
        r.last_purchase_date,

        -- Spend segment (industry-standard thresholds for mobile gaming)
        case
            when r.total_revenue_usd is null            then 'free'
            when r.total_revenue_usd < 5                then 'minnow'
            when r.total_revenue_usd < 50               then 'dolphin'
            else                                             'whale'
        end                                             as spend_segment

    from players p
    left join activity a using (player_id)
    left join revenue  r using (player_id)

)

select * from final
