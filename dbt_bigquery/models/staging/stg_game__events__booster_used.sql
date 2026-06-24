with source as (
    select * from {{ source('mixpanel', 'booster_used') }}
),

deduped as (
    select *
    from source
    qualify row_number() over (partition by insert_id order by time) = 1
)

select
    {{ mixpanel_base_fields() }},
    lower(nullif(trim(booster_type), ''))               as booster_type,
    cast(level_id as int64)                             as level_id,
    coalesce(cast(count as int64), 1)                   as count
from deduped
where insert_id   is not null
  and distinct_id is not null
