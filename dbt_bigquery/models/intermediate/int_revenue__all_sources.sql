-- Canonical union of all revenue streams: IAP receipts (iOS/Android),
-- Stripe one-off charges, and Stripe subscription invoices.
-- player_id for Stripe is resolved via stripe.customer.metadata.player_id.
with stripe_customers as (

    select
        id                                                          as stripe_customer_id,
        nullif(trim(json_extract_scalar(metadata, '$.player_id')), '') as player_id
    from {{ source('stripe', 'customer') }}
    where id is not null

),

iap as (

    select
        receipt_id                                      as revenue_id,
        player_id,
        purchase_timestamp,
        purchase_date,
        product_id,
        product_name,
        price_usd                                       as revenue_usd,
        currency,
        platform,
        country,
        is_subscription,
        subscription_period,
        'iap'                                           as revenue_source

    from {{ ref('stg_purchases__iap_receipts') }}
    where environment = 'production'

),

stripe_charges as (

    select
        sc.charge_id                                    as revenue_id,
        coalesce(cust.player_id, sc.receipt_email)      as player_id,
        sc.charge_timestamp                             as purchase_timestamp,
        sc.purchase_date,
        sc.invoice_id                                   as product_id,
        sc.description                                  as product_name,
        sc.amount_local                                 as revenue_usd,
        sc.currency,
        sc.platform,
        sc.country,
        false                                           as is_subscription,
        cast(null as string)                            as subscription_period,
        'stripe_charge'                                 as revenue_source

    from {{ ref('stg_stripe__charges') }} sc
    left join stripe_customers cust using (stripe_customer_id)

),

stripe_subscriptions as (

    select
        si.subscription_item_id                         as revenue_id,
        cust.player_id,
        inv.invoice_timestamp                           as purchase_timestamp,
        inv.invoice_date                                as purchase_date,
        si.price_id                                     as product_id,
        si.price_nickname                               as product_name,
        inv.amount_paid_local                           as revenue_usd,
        inv.currency,
        'web'                                           as platform,
        cast(null as string)                            as country,
        true                                            as is_subscription,
        si.billing_interval                             as subscription_period,
        'stripe_subscription'                           as revenue_source

    from {{ ref('stg_stripe__subscription_items') }} si
    inner join {{ ref('stg_stripe__invoices') }} inv
        on si.subscription_id = inv.subscription_id
    left join stripe_customers cust
        on inv.stripe_customer_id = cust.stripe_customer_id

),

unioned as (
    select * from iap
    union all
    select * from stripe_charges
    union all
    select * from stripe_subscriptions
)

select * from unioned
