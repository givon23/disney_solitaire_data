select revenue_id, revenue_source, revenue_usd
from {{ ref('fct_revenue') }}
where revenue_usd < 0
