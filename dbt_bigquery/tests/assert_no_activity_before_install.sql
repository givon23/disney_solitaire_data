select
    a.player_id,
    a.event_date,
    p.install_date
from {{ ref('agg_player_daily_activity') }} a
inner join {{ ref('dim_players') }}         p using (player_id)
where a.event_date < p.install_date
