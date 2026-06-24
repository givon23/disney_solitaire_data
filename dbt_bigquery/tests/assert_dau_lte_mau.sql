-- DAU can never exceed 28-day MAU by definition.
select activity_date, platform, country, dau, mau
from {{ ref('agg_dau_mau') }}
where dau > mau
