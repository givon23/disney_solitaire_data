-- Fails when more than 5% of Stripe charges cannot be linked to a known player.
-- A high unmatched rate means the stripe.customer.metadata.player_id mapping is broken.
with stripe_rows as (
    select
        count(*)                                        as total_charges,
        countif(player_id is null)                      as unmatched_charges
    from {{ ref('fct_revenue') }}
    where revenue_source in ('stripe_charge', 'stripe_subscription')
)
select *
from stripe_rows
where safe_divide(unmatched_charges, total_charges) > 0.05
