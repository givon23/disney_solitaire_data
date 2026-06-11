{{ config(materialized = 'table') }}

with activity as (

    select
        player_id,
        install_date,
        event_date,
        days_since_install
    from {{ ref('agg_player_daily_activity') }}

),

cohort_sizes as (

    select
        install_date              as cohort_date,
        count(distinct player_id) as cohort_size
    from {{ ref('dim_players') }}
    group by 1

),

cohort_activity as (

    select
        install_date              as cohort_date,
        days_since_install        as day_n,
        count(distinct player_id) as retained_players
    from activity
    where days_since_install in (0, 1, 3, 7, 14, 30)
    group by 1, 2

),

final as (

    select
        ca.cohort_date,
        ca.day_n,
        ca.retained_players,
        cs.cohort_size,
        round(
            safe_divide(ca.retained_players, cs.cohort_size), 4
        )                         as retention_rate

    from cohort_activity ca
    inner join cohort_sizes cs on ca.cohort_date = cs.cohort_date
    order by 1, 2

)

select * from final
