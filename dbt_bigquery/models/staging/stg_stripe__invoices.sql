with source as (
    select * from {{ source('stripe', 'invoice') }}
),

cleaned as (
    select
        id                                              as invoice_id,
        customer                                        as stripe_customer_id,
        subscription                                    as subscription_id,
        charge                                          as charge_id,

        timestamp_seconds(cast(created as int64))       as invoice_timestamp,
        date(timestamp_seconds(cast(created as int64))) as invoice_date,

        safe_divide(amount_paid, 100)                   as amount_paid_local,
        safe_divide(amount_due,  100)                   as amount_due_local,
        upper(nullif(trim(currency), ''))               as currency,

        lower(status)                                   as status,
        paid                                            as is_paid,
        attempted,

        _fivetran_synced

    from source
    where id   is not null
      and paid = true
)

select * from cleaned
