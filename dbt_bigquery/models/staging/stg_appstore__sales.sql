with source as (

    select * from {{ source('raw', 'appstore_sales_raw') }}

),

cleaned as (

    select
        report_date,
        begin_date,
        end_date,

        provider,
        apple_identifier,
        sku,
        app_name,
        version,
        lower(product_type)                                 as product_type,
        lower(category)                                     as category,

        units,
        customer_price,
        developer_proceeds_usd,
        upper(trim(currency_of_proceeds))                   as currency_of_proceeds,
        upper(country_code)                                 as country_code

    from source
    where report_date is not null

)

select * from cleaned
