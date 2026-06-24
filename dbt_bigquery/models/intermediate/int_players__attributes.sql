with installs as (

    select * from {{ ref('stg_players__installs') }}

),

first_active as (

    select
        player_id,
        min(event_date) as first_active_date
    from {{ ref('stg_game__events__session_start') }}
    group by 1

),

final as (

    select
        i.player_id,
        i.install_date,
        i.install_timestamp,
        i.platform,
        i.country,
        i.media_source,
        i.campaign,
        i.adset,
        i.device_type                                   as device_model,

        case
            when i.media_source = 'organic'
                then 'organic'
            when i.media_source in (
                'Meta', 'Google', 'Apple Search Ads',
                'TikTok', 'ironSource', 'Unity Ads'
            )
                then 'paid'
            else 'other'
        end                                             as acquisition_type,

        coalesce(
            fa.first_active_date,
            i.install_date
        )                                               as first_active_date

    from installs i
    left join first_active fa using (player_id)

)

select * from final
