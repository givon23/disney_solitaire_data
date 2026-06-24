{{ config(materialized = 'table') }}

with revenue as (

    select
        player_id,
        install_date                                    as cohort_date,
        purchase_date,
        days_since_install,
        revenue_usd
    from {{ ref('fct_revenue') }}
    where player_id is not null

),

-- Cumulative revenue per player as of each day_n snapshot
player_snapshots as (

    select
        player_id,
        cohort_date,
        sum(case when days_since_install <= 7  then revenue_usd else 0 end) as ltv_d7,
        sum(case when days_since_install <= 14 then revenue_usd else 0 end) as ltv_d14,
        sum(case when days_since_install <= 30 then revenue_usd else 0 end) as ltv_d30,
        sum(revenue_usd)                                as ltv_total
    from revenue
    group by 1, 2

),

cohort_sizes as (

    select
        install_date                                    as cohort_date,
        count(distinct player_id)                       as cohort_size
    from {{ ref('dim_players') }}
    group by 1

),

paying_counts as (

    select
        cohort_date,
        countif(ltv_d7  > 0)                           as payers_d7,
        countif(ltv_d14 > 0)                           as payers_d14,
        countif(ltv_d30 > 0)                           as payers_d30
    from player_snapshots
    group by 1

),

cohort_revenue as (

    select
        cohort_date,
        sum(ltv_d7)                                    as total_rev_d7,
        sum(ltv_d14)                                   as total_rev_d14,
        sum(ltv_d30)                                   as total_rev_d30,
        sum(ltv_total)                                 as total_rev_all
    from player_snapshots
    group by 1

)

select
    cs.cohort_date,
    cs.cohort_size,
    coalesce(cr.total_rev_d7,  0)                      as total_rev_d7,
    coalesce(cr.total_rev_d14, 0)                      as total_rev_d14,
    coalesce(cr.total_rev_d30, 0)                      as total_rev_d30,
    coalesce(cr.total_rev_all, 0)                      as total_rev_all,

    round(safe_divide(cr.total_rev_d7,  cs.cohort_size), 4) as arpu_d7,
    round(safe_divide(cr.total_rev_d14, cs.cohort_size), 4) as arpu_d14,
    round(safe_divide(cr.total_rev_d30, cs.cohort_size), 4) as arpu_d30,

    round(safe_divide(cr.total_rev_d7,  nullif(pc.payers_d7,  0)), 4) as arppu_d7,
    round(safe_divide(cr.total_rev_d14, nullif(pc.payers_d14, 0)), 4) as arppu_d14,
    round(safe_divide(cr.total_rev_d30, nullif(pc.payers_d30, 0)), 4) as arppu_d30,

    coalesce(pc.payers_d7,  0)                         as payers_d7,
    coalesce(pc.payers_d14, 0)                         as payers_d14,
    coalesce(pc.payers_d30, 0)                         as payers_d30,

    round(safe_divide(pc.payers_d30, cs.cohort_size), 4) as conversion_rate_d30

from cohort_sizes cs
left join cohort_revenue cr using (cohort_date)
left join paying_counts  pc using (cohort_date)
