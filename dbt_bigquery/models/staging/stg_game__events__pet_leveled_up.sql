with source as (
    select * from {{ source('mixpanel', 'pet_leveled_up') }}
),

deduped as (
    select *
    from source
    qualify row_number() over (partition by insert_id order by time) = 1
)

select
    {{ mixpanel_base_fields() }},
    nullif(trim(pet_id), '')                            as pet_id,
    cast(pet_level as int64)                            as pet_level
from deduped
where insert_id   is not null
  and distinct_id is not null
