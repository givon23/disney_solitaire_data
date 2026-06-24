with source as (
    select * from {{ source('mixpanel', 'ad_watched') }}
),

deduped as (
    select *
    from source
    qualify row_number() over (partition by insert_id order by time) = 1
)

select
    {{ mixpanel_base_fields() }},
    lower(nullif(trim(placement),    ''))               as placement,
    lower(nullif(trim(reward_type),  ''))               as reward_type,
    cast(reward_amount as int64)                        as reward_amount
from deduped
where insert_id   is not null
  and distinct_id is not null
