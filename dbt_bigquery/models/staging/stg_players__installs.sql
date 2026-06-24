with source as (

    select * from {{ source('raw', 'appflyer_installs_raw') }}

),

cleaned as (

    select
        appsflyer_id                                        as install_id,
        customer_user_id                                    as player_id,

        install_time                                        as install_timestamp,
        cast(date(install_time) as date)                    as install_date,
        event_time,
        lower(trim(event_name))                             as event_name,

        attributed_touch_type,
        attributed_touch_time,

        coalesce(nullif(trim(media_source), ''), 'organic') as media_source,
        nullif(trim(channel),      '')                      as channel,
        nullif(trim(campaign),     '')                      as campaign,
        nullif(trim(campaign_id),  '')                      as campaign_id,
        nullif(trim(adset),        '')                      as adset,
        nullif(trim(adset_id),     '')                      as adset_id,
        nullif(trim(ad),           '')                      as ad,
        nullif(trim(ad_id),        '')                      as ad_id,

        upper(country_code)                                 as country,
        lower(platform)                                     as platform,
        cast(os_version as string)                          as os_version,
        device_type,
        idfv,
        idfa,
        app_version,
        sdk_version,

        cost_model,
        cost_value,
        cost_currency

    from source
    where customer_user_id is not null

)

select * from cleaned
