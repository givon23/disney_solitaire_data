{{
    config(
        materialized         = 'incremental',
        partition_by         = {'field': 'install_date', 'data_type': 'date'},
        cluster_by           = ['media_source', 'campaign_id', 'country'],
        incremental_strategy = 'insert_overwrite'
    )
}}

with installs as (

    select
        install_date,
        player_id,
        media_source,
        channel,
        campaign,
        campaign_id,
        adset,
        adset_id,
        country,
        platform,
        cost_model,
        cost_value,
        cost_currency
    from {{ ref('stg_players__installs') }}

    {% if is_incremental() %}
        where install_date >= date_sub(current_date(), interval 5 day)
    {% endif %}

),

install_agg as (

    select
        install_date,
        media_source,
        channel,
        campaign,
        campaign_id,
        adset,
        adset_id,
        country,
        platform,
        count(distinct player_id)                       as installs,
        sum(cost_value)                                 as total_cost_usd
    from installs
    group by 1, 2, 3, 4, 5, 6, 7, 8, 9

),

attributed_revenue as (

    select
        p.install_date,
        p.media_source,
        p.campaign_id,
        p.country,
        p.platform,
        sum(r.revenue_usd)                              as attributed_revenue_usd
    from {{ ref('fct_revenue') }} r
    inner join {{ ref('dim_players') }} p using (player_id)

    {% if is_incremental() %}
        where p.install_date >= date_sub(current_date(), interval 5 day)
    {% endif %}

    group by 1, 2, 3, 4, 5

)

select
    ia.install_date,
    ia.media_source,
    ia.channel,
    ia.campaign,
    ia.campaign_id,
    ia.adset,
    ia.adset_id,
    ia.country,
    ia.platform,
    ia.installs,
    ia.total_cost_usd,
    coalesce(ar.attributed_revenue_usd, 0)              as attributed_revenue_usd,
    round(safe_divide(
        coalesce(ar.attributed_revenue_usd, 0),
        nullif(ia.total_cost_usd, 0)
    ), 4)                                               as roas,
    round(safe_divide(
        ia.total_cost_usd, nullif(ia.installs, 0)
    ), 4)                                               as cpi_usd,

    case
        when safe_divide(
            coalesce(ar.attributed_revenue_usd, 0),
            nullif(ia.total_cost_usd, 0)
        ) >= 1.0 then 'profitable'
        when safe_divide(
            coalesce(ar.attributed_revenue_usd, 0),
            nullif(ia.total_cost_usd, 0)
        ) >= 0.5 then 'break_even'
        else           'unprofitable'
    end                                                 as roas_bucket

from install_agg ia
left join attributed_revenue ar
    on  ia.install_date = ar.install_date
    and ia.campaign_id  = ar.campaign_id
    and ia.country      = ar.country
    and ia.platform     = ar.platform
