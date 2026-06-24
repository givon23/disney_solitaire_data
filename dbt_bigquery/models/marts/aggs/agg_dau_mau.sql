{{
    config(
        materialized         = 'incremental',
        partition_by         = {'field': 'activity_date', 'data_type': 'date'},
        cluster_by           = ['platform', 'country'],
        incremental_strategy = 'insert_overwrite'
    )
}}

-- Pull 31 days to compute the 28-day rolling MAU window for the 3 output dates.
-- Only the last 3 days are written (insert_overwrite on those partitions).
with daily_active as (

    select
        event_date                                      as activity_date,
        player_id,
        platform,
        country
    from {{ ref('agg_player_daily_activity') }}

    {% if is_incremental() %}
        where event_date >= date_sub(current_date(), interval 31 day)
    {% endif %}

),

dau as (

    select
        activity_date,
        platform,
        country,
        count(distinct player_id)                       as dau
    from daily_active
    group by 1, 2, 3

),

mau_players as (

    -- For each output date, count distinct players active in the prior 28 days
    select
        d1.activity_date,
        d1.platform,
        d1.country,
        count(distinct d2.player_id)                    as mau_28d
    from dau d1
    join daily_active d2
        on  d2.platform      = d1.platform
        and d2.country       = d1.country
        and d2.activity_date between
            date_sub(d1.activity_date, interval 27 day) and d1.activity_date

    {% if is_incremental() %}
        -- Only compute MAU for the output dates being overwritten
        where d1.activity_date >= date_sub(current_date(), interval 3 day)
    {% endif %}

    group by 1, 2, 3

),

final as (

    select
        dau.activity_date,
        dau.platform,
        dau.country,
        dau.dau,
        mau_players.mau_28d                             as mau,
        round(safe_divide(dau.dau, mau_players.mau_28d), 4) as stickiness_ratio

    from dau
    inner join mau_players using (activity_date, platform, country)

    {% if is_incremental() %}
        where dau.activity_date >= date_sub(current_date(), interval 3 day)
    {% endif %}

)

select * from final
