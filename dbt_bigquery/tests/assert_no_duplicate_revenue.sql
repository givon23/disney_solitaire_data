-- Duplicate revenue_id within a source indicates a pipeline or dedup issue.
select revenue_id, revenue_source, count(*) as cnt
from {{ ref('fct_revenue') }}
group by 1, 2
having count(*) > 1
