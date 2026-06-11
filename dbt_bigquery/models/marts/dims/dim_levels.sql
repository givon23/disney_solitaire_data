{{ config(materialized = 'table') }}

with source as (

    select * from {{ ref('levels') }}

),

final as (

    select
        cast(level_id     as int64) as level_id,
        level_name,
        world_name,
        cast(level_number as int64) as level_number,
        difficulty,
        cast(is_active    as bool)  as is_active

    from source

)

select * from final
