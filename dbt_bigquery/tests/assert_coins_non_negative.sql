select event_id, coins_earned, coins_spent
from {{ ref('stg_game__events') }}
where coins_earned < 0
   or coins_spent  < 0
