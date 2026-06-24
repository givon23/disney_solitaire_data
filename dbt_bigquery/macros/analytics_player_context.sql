-- Appends 10 player-context columns to every analytics enriched event model.
-- Call inside SELECT after `e.*,` — aliases reference CTEs named `p` (dim_players)
-- and `s` (agg_player_segments). Add the corresponding JOINs via
-- {{ analytics_player_context_joins() }}.
{% macro analytics_player_context() %}
    p.install_date,
    date_diff(e.event_date, p.install_date, day)  as days_since_install,
    p.media_source,
    p.campaign,
    p.adset,
    p.acquisition_type,
    s.spend_segment,
    s.engagement_segment,
    s.total_revenue_usd                            as player_ltv_usd,
    s.spend_segment != 'free'                      as is_payer
{% endmacro %}

{% macro analytics_player_context_joins() %}
left join players  p using (player_id)
left join segments s using (player_id)
{% endmacro %}
