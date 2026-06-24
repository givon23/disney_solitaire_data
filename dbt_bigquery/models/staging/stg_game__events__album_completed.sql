with source as (
    select * from {{ source('mixpanel', 'album_completed') }}
),

deduped as (
    select *
    from source
    qualify row_number() over (partition by insert_id order by time) = 1
)

select
    {{ mixpanel_base_fields() }},
    nullif(trim(album_id),   '')                        as album_id,
    nullif(trim(album_name), '')                        as album_name
from deduped
where insert_id   is not null
  and distinct_id is not null
