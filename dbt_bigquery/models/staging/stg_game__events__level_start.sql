with source as (
    select * from {{ source('mixpanel', 'level_start') }}
),

deduped as (
    select *
    from source
    qualify row_number() over (partition by insert_id order by time) = 1
)

select
    {{ mixpanel_base_fields() }},
    cast(level_id as int64)                             as level_id
from deduped
where insert_id   is not null
  and distinct_id is not null
