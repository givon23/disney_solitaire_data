with source as (

    select * from {{ ref('installs') }}
    -- Production: select * from {{ source('raw', 'appsflyer_installs') }}

),

cleaned as (

    select
        install_id,
        player_id,

        cast(install_timestamp as timestamp)         as install_timestamp,
        cast(install_date      as date)              as install_date,
        lower(platform)                              as platform,
        upper(country)                               as country,
        coalesce(
            nullif(trim(media_source), ''),
            'organic'
        )                                            as media_source,
        nullif(trim(campaign), '')                   as campaign,
        nullif(trim(adset),    '')                   as adset,
        device_model

    from source
    where player_id is not null

)

select * from cleaned
