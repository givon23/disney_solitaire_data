{{ config(materialized = 'table') }}

select
    player_id,
    install_date,
    install_timestamp,
    platform,
    country,
    media_source,
    campaign,
    adset,
    device_model,
    acquisition_type,
    first_active_date

from {{ ref('int_players__attributes') }}
