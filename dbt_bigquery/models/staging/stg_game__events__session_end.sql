with source as (
    select * from {{ source('mixpanel', 'session_end') }}
),

deduped as (
    select *
    from source
    qualify row_number() over (partition by insert_id order by time) = 1
)

select
    {{ mixpanel_base_fields() }},
    cast(session_length_seconds as int64)               as session_length_seconds
from deduped
where insert_id   is not null
  and distinct_id is not null
