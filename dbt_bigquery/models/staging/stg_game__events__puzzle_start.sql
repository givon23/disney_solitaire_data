with source as (
    select * from {{ source('mixpanel', 'puzzle_start') }}
),

deduped as (
    select *
    from source
    qualify row_number() over (partition by insert_id order by time) = 1
)

select
    {{ mixpanel_base_fields() }},
    nullif(trim(puzzle_id),   '')                       as puzzle_id,
    lower(nullif(trim(puzzle_type), ''))                as puzzle_type
from deduped
where insert_id   is not null
  and distinct_id is not null
