-- ROAS must not be negative for any paid campaign.
select install_date, campaign_id, media_source, roas
from {{ ref('agg_ua_performance') }}
where media_source != 'organic'
  and roas < 0
