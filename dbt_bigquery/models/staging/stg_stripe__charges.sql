with source as (
    select * from {{ source('stripe', 'charge') }}
),

cleaned as (
    select
        id                                              as charge_id,
        customer                                        as stripe_customer_id,
        invoice                                         as invoice_id,

        timestamp_seconds(cast(created as int64))       as charge_timestamp,
        date(timestamp_seconds(cast(created as int64))) as purchase_date,

        safe_divide(amount,          100)               as amount_local,
        safe_divide(amount_captured, 100)               as amount_captured_local,
        upper(nullif(trim(currency), ''))               as currency,

        lower(status)                                   as status,
        paid,
        refunded,

        nullif(trim(description),    '')                as description,
        nullif(trim(receipt_email),  '')                as receipt_email,

        lower(payment_method_details.type)              as payment_method_type,

        lower(coalesce(
            json_extract_scalar(metadata, '$.platform'), 'web'
        ))                                              as platform,

        upper(nullif(trim(billing_details.address.country), '')) as country,

        metadata                                        as metadata_json,
        _fivetran_synced

    from source
    where id     is not null
      and status = 'succeeded'
      and paid   = true
)

select * from cleaned
