with source as (

    select * from {{ source('raw', 'iap_receipts_raw') }}

),

cleaned as (

    select
        receipt_id,
        player_id,
        transaction_id,
        original_transaction_id,

        purchase_timestamp,
        purchase_date,

        product_id,
        nullif(trim(product_name), '')                      as product_name,
        price_usd,
        price_local,
        upper(trim(currency))                               as currency,

        lower(platform)                                     as platform,
        upper(country)                                      as country,
        lower(environment)                                  as environment,
        is_subscription,
        nullif(trim(subscription_period), '')               as subscription_period,
        store_receipt_status

    from source
    where receipt_id  is not null
      and player_id   is not null

)

select * from cleaned
