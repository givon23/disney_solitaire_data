with source as (
    select * from {{ source('mixpanel', 'pet_fed') }}
),

deduped as (
    select *
    from source
    qualify row_number() over (partition by insert_id order by time) = 1
)

select
    {{ mixpanel_base_fields() }},
    nullif(trim(pet_id),    '')                         as pet_id,
    lower(nullif(trim(item_used), ''))                  as item_used
from deduped
where insert_id   is not null
  and distinct_id is not null
