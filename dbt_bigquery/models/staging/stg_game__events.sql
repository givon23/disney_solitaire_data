with source as (

    -- Development: use seed data
    select * from {{ ref('game_events') }}

    -- Production: swap to source()
    -- select * from {{ source('raw', 'game_events') }}

),

cleaned as (

    select
        event_id,
        player_id,
        session_id,

        cast(event_timestamp as timestamp)           as event_timestamp,
        cast(event_date      as date)                as event_date,
        lower(trim(event_name))                      as event_name,
        nullif(cast(level_id as int64), 0)           as level_id,
        coalesce(cast(coins_earned as int64), 0)     as coins_earned,
        coalesce(cast(coins_spent  as int64), 0)     as coins_spent,
        nullif(trim(booster_type), '')               as booster_type,
        lower(platform)                              as platform,
        upper(country)                               as country,
        app_version

    from source
    where event_id  is not null
      and player_id is not null

)

select * from cleaned
