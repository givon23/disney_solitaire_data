{{
    config(
        materialized         = 'incremental',
        partition_by         = {'field': 'purchase_date', 'data_type': 'date'},
        cluster_by           = ['player_id', 'revenue_source', 'country'],
        incremental_strategy = 'insert_overwrite'
    )
}}

-- 5-day lookback: Stripe + Apple/Google payment notifications can arrive 72h late
with revenue as (

    select *
    from {{ ref('int_revenue__all_sources') }}

    {% if is_incremental() %}
        where purchase_date >= date_sub(current_date(), interval 5 day)
    {% endif %}

),

players as (

    select
        player_id,
        install_date,
        platform                                        as install_platform,
        country                                         as install_country,
        media_source,
        campaign,
        acquisition_type
    from {{ ref('dim_players') }}

)

select
    r.revenue_id,
    r.player_id,
    r.purchase_date,
    r.purchase_timestamp,
    r.product_id,
    r.product_name,
    r.revenue_usd,
    r.currency,
    r.platform,
    r.country,
    r.is_subscription,
    r.subscription_period,
    r.revenue_source,
    p.install_date,
    p.install_platform,
    p.install_country,
    p.media_source,
    p.campaign,
    p.acquisition_type,
    date_diff(r.purchase_date, p.install_date, day)     as days_since_install

from revenue r
left join players p using (player_id)
