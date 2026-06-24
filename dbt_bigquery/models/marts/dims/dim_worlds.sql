{{ config(materialized = 'table') }}

select
    cast(world_id    as int64)   as world_id,
    world_name,
    cast(world_order as int64)   as world_order,
    theme,
    cast(is_active   as bool)    as is_active,
    cast(release_date as date)   as release_date

from {{ ref('worlds') }}
