{{ config(materialized = 'table') }}

select
    cast(level_id     as int64)  as level_id,
    cast(world_id     as int64)  as world_id,
    level_name,
    world_name,
    cast(level_number as int64)  as level_number,
    difficulty,
    cast(is_active    as bool)   as is_active

from {{ ref('levels') }}
