with source as (
    select * from {{ source('stripe', 'subscription_item') }}
),

cleaned as (
    select
        id                                              as subscription_item_id,
        subscription                                    as subscription_id,

        price.id                                        as price_id,
        nullif(trim(price.nickname), '')                as price_nickname,
        safe_divide(price.unit_amount, 100)             as unit_price_local,
        upper(nullif(trim(price.currency), ''))         as currency,
        lower(price.recurring.interval)                 as billing_interval,
        price.recurring.interval_count                  as billing_interval_count,

        quantity,
        _fivetran_synced

    from source
    where id is not null
)

select * from cleaned
