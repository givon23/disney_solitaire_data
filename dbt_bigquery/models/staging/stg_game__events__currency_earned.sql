with source as (
    select * from {{ source('mixpanel', 'currency_earned') }}
),

deduped as (
    select *
    from source
    qualify row_number() over (partition by insert_id order by time) = 1
)

select
    {{ mixpanel_base_fields() }},
    lower(nullif(trim(currency_type), ''))              as currency_type,
    cast(amount       as int64)                         as amount,
    cast(balance_after as int64)                        as balance_after,
    nullif(trim(source), '')                            as earned_source
from deduped
where insert_id   is not null
  and distinct_id is not null
